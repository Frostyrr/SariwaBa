"""Reusable image validation, telemetry rejection, and media cleanup helpers."""

from PIL import Image, ImageOps, UnidentifiedImageError
try:
    from pillow_heif import register_heif_opener
    register_heif_opener()
except ImportError:
    pass
from rest_framework import status
from rest_framework.response import Response

from .models import ClassificationTelemetryLog

MAX_FILE_SIZE_BYTES = 5 * 1024 * 1024  # 5 MB
MAX_EYE_SOURCE_BYTES = 10 * 1024 * 1024  # 10 MB
MIN_IMAGE_DIMENSION = 32
MAX_IMAGE_DIMENSION = 4096
MAX_IMAGE_PIXELS = 16_777_216  # 4096 x 4096
MAX_EYE_SOURCE_DIMENSION = 8192
MAX_EYE_SOURCE_PIXELS = 50_331_648  # Up to ~50 MP smartphone camera whole-fish photos

ALLOWED_CONTENT_TYPES = {
    "image/jpeg",
    "image/jpg",
    "image/png",
    "image/webp",
    "image/heic",
    "image/heif",
    "image/heic-sequence",
    "image/heif-sequence",
    "application/octet-stream",
    "",
}
ALLOWED_DECODED_FORMATS = {"JPEG", "PNG", "WEBP", "HEIF", "HEIC"}
ALLOWED_REGION_TYPES = {"auto", "eye", "gill"}

PRELIMINARY_DISCLAIMER = (
    "This is a preliminary visual freshness assessment and does not guarantee food safety."
)


class ImageValidationError(ValueError):
    """Structured error raised when an uploaded image fails pre-inference checks."""

    def __init__(self, *, telemetry_status, error_code, message, http_status=status.HTTP_400_BAD_REQUEST):
        super().__init__(message)
        self.telemetry_status = telemetry_status
        self.error_code = error_code
        self.message = message
        self.http_status = http_status


def error_response(code, message, http_status=status.HTTP_400_BAD_REQUEST):
    """Build a consistent JSON error payload."""
    return Response(
        {"error": {"code": code, "message": message}},
        status=http_status,
    )


def reject_classification(
    *,
    user,
    region_type="",
    telemetry_status,
    error_code,
    message,
    http_status=status.HTTP_400_BAD_REQUEST,
    latency_ms=None,
    confidence=None,
):
    """Persist an append-only telemetry record and return the matching error Response."""
    ClassificationTelemetryLog.objects.create(
        user=user,
        region_type=region_type,
        status=telemetry_status,
        latency_ms=latency_ms,
        error_code=error_code,
        confidence=confidence,
    )
    return error_response(error_code, message, http_status=http_status)


def decode_and_validate_upload(
    image_file,
    *,
    max_bytes,
    max_dimension,
    max_pixels,
    check_content_type=True,
    too_large_status=status.HTTP_400_BAD_REQUEST,
    too_large_message="Image must not exceed 5 MB.",
    empty_message="The uploaded image file is empty.",
    unsupported_format_message=(
        "Decoded image format is not supported. Only JPEG, PNG, WebP, and HEIC images are allowed."
    ),
    dimensions_error_code="INVALID_IMAGE_DIMENSIONS",
    invalid_format_as_dimensions=False,
    thumbnail_to=None,
):
    """
    Validate file size, optional MIME type, decoded format, dimensions, and pixel integrity
    in a single Pillow pass. Returns (orientation-normalized RGB PIL.Image, decoded_format).
    """
    if image_file is None or image_file.size <= 0:
        raise ImageValidationError(
            telemetry_status="REJECTED_EMPTY",
            error_code="EMPTY_IMAGE",
            message=empty_message,
            http_status=status.HTTP_400_BAD_REQUEST,
        )

    if image_file.size > max_bytes:
        raise ImageValidationError(
            telemetry_status="REJECTED_SIZE",
            error_code="IMAGE_TOO_LARGE",
            message=too_large_message,
            http_status=too_large_status,
        )

    if check_content_type:
        content_type = (image_file.content_type or "").lower().strip()
        if content_type not in ALLOWED_CONTENT_TYPES:
            raise ImageValidationError(
                telemetry_status="REJECTED_UNSUPPORTED_TYPE",
                error_code="UNSUPPORTED_IMAGE_TYPE",
                message="Only JPEG, PNG, WebP, and HEIC images are allowed.",
                http_status=status.HTTP_400_BAD_REQUEST,
            )

    try:
        if hasattr(image_file, "seek"):
            image_file.seek(0)
        with Image.open(image_file) as img:
            decoded_format = (img.format or "").upper()
            width, height = img.size

            if decoded_format not in ALLOWED_DECODED_FORMATS:
                if invalid_format_as_dimensions:
                    raise ImageValidationError(
                        telemetry_status="REJECTED_DIMENSIONS",
                        error_code=dimensions_error_code,
                        message="Photo format or dimensions are outside supported limits.",
                        http_status=status.HTTP_400_BAD_REQUEST,
                    )
                raise ImageValidationError(
                    telemetry_status="REJECTED_UNSUPPORTED_TYPE",
                    error_code="UNSUPPORTED_IMAGE_TYPE",
                    message=unsupported_format_message,
                    http_status=status.HTTP_400_BAD_REQUEST,
                )

            if (
                width < MIN_IMAGE_DIMENSION
                or height < MIN_IMAGE_DIMENSION
                or width > max_dimension
                or height > max_dimension
                or (width * height) > max_pixels
            ):
                if invalid_format_as_dimensions:
                    msg = "Photo format or dimensions are outside supported limits."
                else:
                    msg = (
                        f"Image dimensions ({width}x{height}) are outside the allowed range "
                        f"({MIN_IMAGE_DIMENSION}x{MIN_IMAGE_DIMENSION} to {max_dimension}x{max_dimension} px)."
                    )
                raise ImageValidationError(
                    telemetry_status="REJECTED_DIMENSIONS",
                    error_code=dimensions_error_code,
                    message=msg,
                    http_status=status.HTTP_400_BAD_REQUEST,
                )

            # Single-pass full pixel decode catches truncated/corrupted streams without reopening
            img.load()
            rgb_image = ImageOps.exif_transpose(img).convert("RGB")
            if thumbnail_to is not None and (
                rgb_image.width > thumbnail_to or rgb_image.height > thumbnail_to
            ):
                rgb_image.thumbnail((thumbnail_to, thumbnail_to), Image.Resampling.LANCZOS)

        if hasattr(image_file, "seek"):
            image_file.seek(0)
        return rgb_image, decoded_format
    except ImageValidationError:
        raise
    except Image.DecompressionBombError:
        raise ImageValidationError(
            telemetry_status="REJECTED_DIMENSIONS",
            error_code="INVALID_IMAGE" if invalid_format_as_dimensions else "INVALID_IMAGE_DIMENSIONS",
            message=(
                "The uploaded file could not be decoded as a valid image."
                if invalid_format_as_dimensions
                else "Image resolution exceeds safe processing limits."
            ),
            http_status=status.HTTP_400_BAD_REQUEST,
        )
    except (UnidentifiedImageError, OSError, SyntaxError, ValueError):
        raise ImageValidationError(
            telemetry_status="REJECTED_CORRUPTED",
            error_code="INVALID_IMAGE",
            message="The uploaded file could not be decoded as a valid image.",
            http_status=status.HTTP_400_BAD_REQUEST,
        )


def delete_scan_image(record):
    """Best-effort removal of a ClassificationHistory image file from storage."""
    if getattr(record, "image", None):
        try:
            record.image.delete(save=False)
        except Exception:
            pass
