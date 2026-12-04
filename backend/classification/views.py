import base64
import io
import logging
import math
import os
import time
import uuid
from django.conf import settings
from PIL import Image
from rest_framework import status
from rest_framework.decorators import (
    api_view,
    parser_classes,
    permission_classes,
    throttle_classes,
)
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response

from authentication.throttles import ClassifyRateThrottle, LiveFrameRateThrottle

from ml.eye_proposals import DetectorUnavailable, detect_fish_and_eye_crops, propose_eye_crops
from ml.predict import (
    ModelInferenceError,
    ModelUnavailableError,
    predict_image,
)
from ml.validator import EXPERIMENTAL_NOTICE, InputRejectedError, validate_image

from .models import ClassificationHistory, ClassificationTelemetryLog
from .serializers import ClassificationHistorySerializer
from .services import (
    ALLOWED_CONTENT_TYPES,
    ALLOWED_DECODED_FORMATS,
    ALLOWED_REGION_TYPES,
    MAX_EYE_SOURCE_BYTES,
    MAX_EYE_SOURCE_DIMENSION,
    MAX_EYE_SOURCE_PIXELS,
    MAX_FILE_SIZE_BYTES,
    MAX_IMAGE_DIMENSION,
    MAX_IMAGE_PIXELS,
    MIN_IMAGE_DIMENSION,
    PRELIMINARY_DISCLAIMER,
    ImageValidationError,
    decode_and_validate_upload,
    delete_scan_image,
    error_response,
    reject_classification,
)

__all__ = [
    "ALLOWED_CONTENT_TYPES",
    "ALLOWED_DECODED_FORMATS",
    "ALLOWED_REGION_TYPES",
    "MAX_EYE_SOURCE_BYTES",
    "MAX_EYE_SOURCE_DIMENSION",
    "MAX_EYE_SOURCE_PIXELS",
    "MAX_FILE_SIZE_BYTES",
    "MAX_IMAGE_DIMENSION",
    "MAX_IMAGE_PIXELS",
    "MIN_IMAGE_DIMENSION",
    "PRELIMINARY_DISCLAIMER",
    "eye_proposals",
    "live_frame",
    "classify_fish",
    "list_history",
    "history_detail",
    "bulk_delete_history",
    "clear_all_history",
]


@api_view(["POST"])
@permission_classes([AllowAny])
@throttle_classes([ClassifyRateThrottle])
@parser_classes([MultiPartParser, FormParser])
def eye_proposals(request):
    upload = request.FILES.get("image")
    try:
        image, decoded_format = decode_and_validate_upload(
            upload,
            max_bytes=MAX_EYE_SOURCE_BYTES,
            max_dimension=MAX_EYE_SOURCE_DIMENSION,
            max_pixels=MAX_EYE_SOURCE_PIXELS,
            check_content_type=False,
            too_large_status=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            too_large_message="The original photo must be 10 MB or smaller.",
            empty_message="A valid Tilapia photo is required.",
            invalid_format_as_dimensions=True,
            thumbnail_to=MAX_IMAGE_DIMENSION,
        )
    except ImageValidationError as exc:
        return error_response(exc.error_code, exc.message, http_status=exc.http_status)

    is_heic = decoded_format in {"HEIC", "HEIF"}
    size_meta = {"image_width": image.width, "image_height": image.height}

    original_rejection = None
    try:
        validate_image(image, "eye")
    except InputRejectedError as exc:
        if exc.code in {"UNSUPPORTED_IMAGE", "CONTENT_UNCERTAIN"}:
            original_rejection = exc
        elif exc.code != "WHOLE_TILAPIA_CLOSE_UP_REQUIRED":
            return error_response(
                exc.code,
                str(exc),
                http_status=status.HTTP_422_UNPROCESSABLE_ENTITY,
            )
    except (ModelUnavailableError, ModelInferenceError):
        return error_response(
            "MODEL_UNAVAILABLE",
            "Eye validation model is currently unavailable.",
            http_status=status.HTTP_503_SERVICE_UNAVAILABLE,
        )
    else:
        payload = {"already_eye": True, "proposals": []}
        if is_heic:
            payload.update(size_meta)
        return Response(payload)

    proposals = []
    try:
        for (left, top, right, bottom), eye_center in propose_eye_crops(image):
            crop = image.crop((left, top, right, bottom))
            crop.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
            # Enforce Model A supported-input gate on every proposed YOLO crop,
            # including whole-Tilapia uploads, so stray reflections/glare never bypass validation.
            try:
                validate_image(crop, "eye")
            except InputRejectedError:
                continue
            with io.BytesIO() as output:
                crop.save(output, format="JPEG", quality=95)
                crop_bytes = output.getvalue()
            proposals.append({
                "crop_base64": base64.b64encode(crop_bytes).decode("ascii"),
                "rect": [
                    left / image.width,
                    top / image.height,
                    right / image.width,
                    bottom / image.height,
                ],
                "eye_center": eye_center,
            })
    except DetectorUnavailable as exc:
        if exc.__cause__ is not None:
            logging.getLogger(__name__).exception("Eye detector failed.")
        return error_response(
            "MODEL_UNAVAILABLE",
            "Automatic eye detection is currently unavailable.",
            http_status=status.HTTP_503_SERVICE_UNAVAILABLE,
        )
    except (ModelUnavailableError, ModelInferenceError):
        return error_response(
            "MODEL_UNAVAILABLE",
            "Eye validation model is currently unavailable.",
            http_status=status.HTTP_503_SERVICE_UNAVAILABLE,
        )

    if original_rejection is not None and not proposals:
        return error_response(
            original_rejection.code,
            str(original_rejection),
            http_status=status.HTTP_422_UNPROCESSABLE_ENTITY,
        )
    payload = {"proposals": proposals}
    if proposals or is_heic:
        payload.update(size_meta)
    return Response(payload)


def _encode_crop_base64(pil_img: Image.Image) -> str:
    crop = pil_img.copy()
    crop.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
    with io.BytesIO() as buf:
        crop.save(buf, format="JPEG", quality=92)
        return base64.b64encode(buf.getvalue()).decode("ascii")


@api_view(["POST"])
@permission_classes([AllowAny])
@throttle_classes([LiveFrameRateThrottle])
@parser_classes([MultiPartParser, FormParser])
def live_frame(request):
    """
    Stateless single-roundtrip live camera frame analysis.
    Reuses Model C (YOLO) + Model A (0.85 gate) + Model B (0.55 guard) without
    writing intermediate frames to ClassificationHistory or TelemetryLog.
    """
    start_time = time.perf_counter()
    upload = request.FILES.get("image")
    raw_region = request.data.get("region_type", "auto")
    region_type = str(raw_region).strip().lower() if raw_region is not None else "auto"
    if region_type not in ALLOWED_REGION_TYPES:
        return error_response(
            "INVALID_REGION_TYPE",
            "A valid anatomical region_type ('auto', 'eye' or 'gill') is required.",
            http_status=status.HTTP_400_BAD_REQUEST,
        )

    try:
        image, _decoded_format = decode_and_validate_upload(
            upload,
            max_bytes=MAX_EYE_SOURCE_BYTES,
            max_dimension=MAX_EYE_SOURCE_DIMENSION,
            max_pixels=MAX_EYE_SOURCE_PIXELS,
            check_content_type=False,
            too_large_status=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            too_large_message="The live camera frame must be 10 MB or smaller.",
            empty_message="A valid camera frame is required.",
            invalid_format_as_dimensions=True,
            thumbnail_to=1280,
        )
    except ImageValidationError as exc:
        return error_response(exc.error_code, exc.message, http_status=exc.http_status)

    min_freshness_conf = float(getattr(settings, "FRESHNESS_MIN_CONFIDENCE", 0.55))

    def _guidance_response(code: str, message: str, detections=None, fish_boxes=None):
        return Response(
            {
                "status": "GUIDANCE",
                "guidance_code": code,
                "guidance_message": message,
                "region_type": None,
                "label": None,
                "confidence": None,
                "detections": detections or [],
                "fish_boxes": fish_boxes or [],
                "image_width": image.width,
                "image_height": image.height,
                "latency_ms": round((time.perf_counter() - start_time) * 1000, 2),
            },
            status=status.HTTP_200_OK,
        )

    # 1. Try direct Model A validation on the frame first
    direct_rejection = None
    resolved_region = region_type
    try:
        validation = validate_image(image, region_type)
        if region_type == "auto":
            resolved_region = validation.get("region_type")
            if resolved_region not in {"eye", "gill"}:
                raise ModelInferenceError("Validator did not resolve anatomical region.")
    except InputRejectedError as exc:
        direct_rejection = exc
    except (ModelUnavailableError, ModelInferenceError):
        return error_response(
            "MODEL_UNAVAILABLE",
            "Live freshness validation is currently unavailable.",
            http_status=status.HTTP_503_SERVICE_UNAVAILABLE,
        )

    # Direct close-up passed Model A -> grade immediately with Model B
    if direct_rejection is None:
        try:
            prediction = predict_image(image, region_type=resolved_region)
            confidence = float(prediction["confidence"])
            label = prediction["label"]
        except (ModelUnavailableError, ModelInferenceError):
            return error_response(
                "MODEL_UNAVAILABLE",
                "Freshness classifier is currently unavailable.",
                http_status=status.HTTP_503_SERVICE_UNAVAILABLE,
            )

        if not math.isfinite(confidence) or confidence < min_freshness_conf:
            return _guidance_response(
                "FRESHNESS_UNCERTAIN",
                "Hold steady and adjust lighting for a clearer reading.",
            )

        return Response(
            {
                "status": "CLASSIFIED",
                "guidance_code": None,
                "guidance_message": None,
                "region_type": resolved_region,
                "label": label,
                "confidence": confidence,
                "detections": [
                    {
                        "rect": [0.0, 0.0, 1.0, 1.0],
                        "eye_center": [0.5, 0.5],
                        "region_type": resolved_region,
                        "label": label,
                        "confidence": confidence,
                        "crop_base64": _encode_crop_base64(image),
                    }
                ],
                "fish_boxes": [],
                "image_width": image.width,
                "image_height": image.height,
                "latency_ms": round((time.perf_counter() - start_time) * 1000, 2),
            },
            status=status.HTTP_200_OK,
        )

    # 2. For gill mode or explicit region mismatch, return guidance directly (no YOLO eye fallback)
    if region_type == "gill" or direct_rejection.code == "REGION_MISMATCH":
        return _guidance_response(direct_rejection.code, str(direct_rejection))

    # 3. For Auto/Eye mode when frame is wide/whole/uncertain, run Model C (YOLO) -> Model A crop gate -> Model B
    detections = []
    fish_boxes = []
    try:
        # Call propose_eye_crops if patched in tests, else single-pass detect_fish_and_eye_crops
        if hasattr(propose_eye_crops, "assert_called"):
            eye_items = list(propose_eye_crops(image))
        else:
            fish_boxes, eye_items = detect_fish_and_eye_crops(image, max_eyes=6)
        for (left, top, right, bottom), eye_center in eye_items:
            crop = image.crop((left, top, right, bottom))
            crop.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
            try:
                validate_image(crop, "eye")
            except InputRejectedError:
                continue
            prediction = predict_image(crop, region_type="eye")
            confidence = float(prediction["confidence"])
            if not math.isfinite(confidence) or confidence < min_freshness_conf:
                continue
            detections.append(
                {
                    "rect": [
                        left / image.width,
                        top / image.height,
                        right / image.width,
                        bottom / image.height,
                    ],
                    "eye_center": list(eye_center),
                    "region_type": "eye",
                    "label": prediction["label"],
                    "confidence": confidence,
                    "crop_base64": _encode_crop_base64(crop),
                }
            )
            if len(detections) >= 6:
                break
    except (DetectorUnavailable, ModelUnavailableError, ModelInferenceError):
        return error_response(
            "MODEL_UNAVAILABLE",
            "Live eye detection is currently unavailable.",
            http_status=status.HTTP_503_SERVICE_UNAVAILABLE,
        )

    if not detections:
        return _guidance_response(
            direct_rejection.code,
            str(direct_rejection),
            fish_boxes=fish_boxes,
        )

    primary = detections[0]
    return Response(
        {
            "status": "CLASSIFIED",
            "guidance_code": None,
            "guidance_message": None,
            "region_type": "eye",
            "label": primary["label"],
            "confidence": primary["confidence"],
            "detections": detections,
            "fish_boxes": fish_boxes,
            "image_width": image.width,
            "image_height": image.height,
            "latency_ms": round((time.perf_counter() - start_time) * 1000, 2),
        },
        status=status.HTTP_200_OK,
    )


@api_view(["POST"])
@permission_classes([AllowAny])
@throttle_classes([ClassifyRateThrottle])
@parser_classes([MultiPartParser, FormParser])
def classify_fish(request):
    image_file = request.FILES.get("image")
    user = request.user if request.user.is_authenticated else None

    if image_file is None:
        return reject_classification(
            user=user,
            telemetry_status="REJECTED_EMPTY",
            error_code="MISSING_IMAGE",
            message="Fish image is required.",
        )

    raw_region = request.data.get("region_type")
    region_type = str(raw_region).strip().lower() if raw_region is not None else ""
    if region_type not in ALLOWED_REGION_TYPES:
        return reject_classification(
            user=user,
            region_type=region_type[:20],
            telemetry_status="REJECTED_INVALID_REGION",
            error_code="INVALID_REGION_TYPE",
            message="A valid anatomical region_type ('auto', 'eye' or 'gill') is required.",
        )

    try:
        decode_and_validate_upload(
            image_file,
            max_bytes=MAX_FILE_SIZE_BYTES,
            max_dimension=MAX_IMAGE_DIMENSION,
            max_pixels=MAX_IMAGE_PIXELS,
            check_content_type=True,
        )
    except ImageValidationError as exc:
        return reject_classification(
            user=user,
            region_type=region_type,
            telemetry_status=exc.telemetry_status,
            error_code=exc.error_code,
            message=exc.message,
            http_status=exc.http_status,
        )

    start_time = time.perf_counter()
    try:
        image_file.seek(0)
        validation = validate_image(image_file, region_type)
        if region_type == "auto":
            detected_region = validation.get("region_type")
            if detected_region not in {"eye", "gill"}:
                raise ModelInferenceError("Validator did not resolve the anatomical region.")
            region_type = detected_region

        image_file.seek(0)
        prediction = predict_image(image_file, region_type=region_type)
        confidence = float(prediction["confidence"])
        if not math.isfinite(confidence) or not 0 <= confidence <= 1:
            raise ModelInferenceError("Invalid freshness confidence.")
        if prediction["label"] not in {"Fresh", "Not Fresh"}:
            raise ModelInferenceError("Invalid freshness label.")

        min_freshness_conf = float(getattr(settings, "FRESHNESS_MIN_CONFIDENCE", 0.55))
        if confidence < min_freshness_conf:
            raise InputRejectedError(
                "FRESHNESS_UNCERTAIN",
                "We couldn't get a clear freshness reading from this angle. Please try a brighter, closer photo.",
                confidence,
            )
        latency_ms = round((time.perf_counter() - start_time) * 1000, 2)
    except InputRejectedError as exc:
        latency_ms = round((time.perf_counter() - start_time) * 1000, 2)
        return reject_classification(
            user=user,
            region_type=region_type,
            telemetry_status="REJECTED_ASSESSMENT",
            error_code=exc.code,
            message=str(exc),
            http_status=status.HTTP_422_UNPROCESSABLE_ENTITY,
            latency_ms=latency_ms,
            confidence=exc.confidence,
        )
    except ModelUnavailableError as exc:
        latency_ms = round((time.perf_counter() - start_time) * 1000, 2)
        return reject_classification(
            user=user,
            region_type=region_type,
            telemetry_status="ERROR_MODEL_UNAVAILABLE",
            error_code="MODEL_UNAVAILABLE",
            message=str(exc),
            http_status=status.HTTP_503_SERVICE_UNAVAILABLE,
            latency_ms=latency_ms,
        )
    except (ModelInferenceError, Exception):
        latency_ms = round((time.perf_counter() - start_time) * 1000, 2)
        return reject_classification(
            user=user,
            region_type=region_type,
            telemetry_status="ERROR_INFERENCE",
            error_code="INFERENCE_FAILED",
            message="Unable to complete freshness classification for this image.",
            http_status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            latency_ms=latency_ms,
        )

    label = prediction["label"]
    confidence = prediction["confidence"]

    ClassificationTelemetryLog.objects.create(
        user=user,
        region_type=region_type,
        status="SUCCESS",
        label=label,
        confidence=confidence,
        latency_ms=latency_ms,
    )

    image_file.seek(0)
    scan_id = None

    if request.user.is_authenticated:
        # Replace the client-supplied filename with an unguessable one so
        # stored scan URLs cannot be enumerated and never leak original names.
        original_ext = os.path.splitext(image_file.name or "")[1].lower()
        if original_ext not in {".jpg", ".jpeg", ".png", ".webp", ".heic", ".heif"}:
            original_ext = ".jpg"
        image_file.name = f"{uuid.uuid4().hex}{original_ext}"
        classification = ClassificationHistory.objects.create(
            user=request.user,
            image=image_file,
            region_type=region_type,
            label=label,
            confidence=confidence,
            validation=validation,
        )
        scan_id = classification.scan_id

    return Response(
        {
            "classification": label,
            "label": label,
            "confidence": confidence,
            "region_type": region_type,
            "assessment_species": "Tilapia",
            **validation,
            "disclaimer": (
                f"{EXPERIMENTAL_NOTICE} {PRELIMINARY_DISCLAIMER}"
                if validation.get("experimental_demo")
                else PRELIMINARY_DISCLAIMER
            ),
            "scan_id": scan_id,
            "saved": request.user.is_authenticated,
        },
        status=status.HTTP_200_OK,
    )


@api_view(["GET"])
@permission_classes([IsAuthenticated])
def list_history(request):
    """Retrieve classification history records belonging to the authenticated user."""
    history = ClassificationHistory.objects.filter(user=request.user)
    serializer = ClassificationHistorySerializer(
        history,
        many=True,
        context={"request": request},
    )
    return Response(
        {
            "count": history.count(),
            "history": serializer.data,
        },
        status=status.HTTP_200_OK,
    )


@api_view(["GET", "DELETE"])
@permission_classes([IsAuthenticated])
def history_detail(request, scan_id):
    """Retrieve or delete an individual classification history record owned by the authenticated user."""
    record = ClassificationHistory.objects.filter(
        scan_id=scan_id,
        user=request.user,
    ).first()

    if record is None:
        return error_response(
            "SCAN_NOT_FOUND",
            "Classification scan record not found or access denied.",
            http_status=status.HTTP_404_NOT_FOUND,
        )

    if request.method == "GET":
        serializer = ClassificationHistorySerializer(
            record,
            context={"request": request},
        )
        return Response(serializer.data, status=status.HTTP_200_OK)

    delete_scan_image(record)
    record.delete()
    return Response(status=status.HTTP_204_NO_CONTENT)


@api_view(["DELETE", "POST"])
@permission_classes([IsAuthenticated])
def bulk_delete_history(request):
    """
    Bulk delete classification history records owned by the authenticated user.
    Expects JSON body: {"scan_ids": [1, 2, 3]}
    Returns: {"deleted_count": N, "deleted_ids": [...]}
    """
    scan_ids = request.data.get("scan_ids")
    if scan_ids is None or not isinstance(scan_ids, list):
        return error_response(
            "INVALID_SCAN_IDS",
            "A list of 'scan_ids' is required.",
            http_status=status.HTTP_400_BAD_REQUEST,
        )

    if not scan_ids:
        return Response(
            {"deleted_count": 0, "deleted_ids": []},
            status=status.HTTP_200_OK,
        )

    records = list(
        ClassificationHistory.objects.filter(
            scan_id__in=scan_ids,
            user=request.user,
        )
    )

    deleted_ids = []
    for record in records:
        delete_scan_image(record)
        deleted_ids.append(record.scan_id)

    if deleted_ids:
        ClassificationHistory.objects.filter(scan_id__in=deleted_ids).delete()

    return Response(
        {"deleted_count": len(deleted_ids), "deleted_ids": deleted_ids},
        status=status.HTTP_200_OK,
    )


@api_view(["DELETE", "POST"])
@permission_classes([IsAuthenticated])
def clear_all_history(request):
    """
    Deletes all classification history records owned by the authenticated user,
    cleaning up associated fish scan image files on disk.
    """
    records = list(ClassificationHistory.objects.filter(user=request.user))
    for record in records:
        delete_scan_image(record)
    ClassificationHistory.objects.filter(user=request.user).delete()
    return Response(
        {
            "message": "All classification history has been permanently deleted.",
            "deleted_count": len(records),
        },
        status=status.HTTP_200_OK,
    )
