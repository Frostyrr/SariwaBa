"""Build a leak-free, multi-source Model B freshness manifest (train/val/test).

Combines deduplicated eye/gill imagery from Tilapia_Dataset1, Tilapia_Dataset2,
subsampled datasets/tilapia (keeping each video/specimen folder wholly in one split),
balanced local_collection Batch 1 photos (optional), and plug-and-play per-specimen
local mini-batches (e.g. fish_1..fish_4) with optional cross-split perceptual dHash
deduplication so zero exact or near-duplicate frames leak across train/val/test.

Usage (from backend):
    python -m ml.prepare_freshness_manifest \
        --include-balanced-local \
        --perceptual-dedup 6 \
        --output datasets/local_collection/training_runs/dec01_dedup_robust/model_b_manifest.csv
"""
import argparse
import csv
import hashlib
from collections import Counter
from pathlib import Path

from PIL import Image, ImageOps

BASE_DIR = Path(__file__).resolve().parent.parent
DATASETS_DIR = BASE_DIR / "datasets"
CHALLENGE_DIR = BASE_DIR / "ml" / "challenge_images"
EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}


def sha256_file(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def rel_path(path: Path) -> str:
    return path.resolve().relative_to(BASE_DIR.resolve()).as_posix()


def list_images(folder: Path):
    if not folder.exists():
        return []
    return sorted(
        p for p in folder.rglob("*")
        if p.is_file() and p.suffix.lower() in EXTENSIONS
    )


def subsample(paths, limit):
    if limit is None or len(paths) <= limit:
        return list(paths)
    step = len(paths) / limit
    return [paths[int(i * step)] for i in range(limit)]


def compute_dhash_pair(path: Path):
    """Return 64-bit dHash for the image and its horizontal mirror."""
    with Image.open(path) as raw:
        raw.draft("L", (64, 64))
        im = ImageOps.exif_transpose(raw).convert("L").resize((9, 8), Image.Resampling.BILINEAR)
        px = list(im.get_flattened_data()) if hasattr(im, "get_flattened_data") else list(im.getdata())

        def _bits(pixels, mirror=False):
            bits = 0
            for row in range(8):
                base = row * 9
                if mirror:
                    for col in range(8, 0, -1):
                        bits = (bits << 1) | (1 if pixels[base + col] > pixels[base + col - 1] else 0)
                else:
                    for col in range(8):
                        bits = (bits << 1) | (1 if pixels[base + col] > pixels[base + col + 1] else 0)
            return bits

        return _bits(px, False), _bits(px, True)


def _infer_label_and_region(rel_parts):
    joined = "/".join(p.lower() for p in rel_parts)
    if "nonfresh" in joined or "non_fresh" in joined or "not_fresh" in joined or "notfresh" in joined or "day_03" in joined or "day 3" in joined or "spoiled" in joined:
        freshness = "NonFresh"
    elif "fresh" in joined or "day_01" in joined or "day 1" in joined:
        freshness = "Fresh"
    else:
        return None, None

    if "gill" in joined:
        region = "gill"
    elif "eye" in joined:
        region = "eye"
    else:
        return None, None
    return freshness, region


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--output",
        type=Path,
        default=DATASETS_DIR / "local_collection/validator_v2_metadata/model_b_unified_manifest.csv",
    )
    parser.add_argument(
        "--include-local-fresh",
        action="store_true",
        help="Include local Day 1 eye/gill photos as Fresh in train.",
    )
    parser.add_argument(
        "--include-balanced-local",
        action="store_true",
        help="Include the 1:1 balanced Batch 1 local_collection mix (Days 1-2 Fresh + Day 3 NonFresh + YOLO eye crops) in train.",
    )
    parser.add_argument(
        "--local-nonfresh-dirs",
        type=Path,
        nargs="*",
        default=[],
        help="Optional local Non-Fresh eye/gill folders (e.g. Day 3/Day 4) to add to train.",
    )
    parser.add_argument(
        "--local-specimen-batch",
        type=Path,
        default=None,
        help="Optional root directory containing per-fish folders (e.g. fish_1..fish_4) with fresh/nonfresh eyes/gills.",
    )
    parser.add_argument(
        "--val-specimens",
        nargs="*",
        default=["fish_3"],
        help="Specimen folder names inside --local-specimen-batch assigned strictly to val.",
    )
    parser.add_argument(
        "--test-specimens",
        nargs="*",
        default=["fish_4"],
        help="Specimen folder names inside --local-specimen-batch assigned strictly to test.",
    )
    parser.add_argument(
        "--perceptual-dedup",
        type=int,
        default=0,
        help="If > 0, drop cross-split near-duplicates within this dHash Hamming distance (recommended: 6).",
    )
    parser.add_argument("--kaggle-cap-per-group", type=int, default=40)
    args = parser.parse_args()

    protected_hashes = {sha256_file(p) for p in list_images(CHALLENGE_DIR)}
    seen_hashes = set()
    candidates = []

    def stage(path: Path, region: str, freshness: str, group_key: str, split: str, source: str):
        h = sha256_file(path)
        if h in protected_hashes or h in seen_hashes:
            return False
        seen_hashes.add(h)
        candidates.append({
            "path": path,
            "image_path": rel_path(path),
            "region": region,
            "freshness_label": freshness,
            "label_source": source,
            "group_key": group_key,
            "split": split,
        })
        return True

    # 1. Tilapia_Dataset1 & Tilapia_Dataset2 (mata=eye, insang=gill; skip kulit=whole/skin)
    for ds_name in ("Tilapia_Dataset1", "Tilapia_Dataset2"):
        ds_root = DATASETS_DIR / ds_name
        if not ds_root.exists():
            continue
        for ds_split, out_split in (("train", "train"), ("valid", "val"), ("test", "test")):
            for cls_dir, freshness in (("Segar", "Fresh"), ("Tidak Segar", "NonFresh")):
                for p in list_images(ds_root / ds_split / cls_dir):
                    name = p.name.lower()
                    if name.startswith("mata_"):
                        region = "eye"
                    elif name.startswith("insang_"):
                        region = "gill"
                    else:
                        continue
                    stage(p, region, freshness, f"{ds_name}_{out_split}_{cls_dir}_{region}", out_split, ds_name)

    # 2. Kaggle datasets/tilapia (subsampled per specimen/day folder; NO 50-frame block leakage!)
    til = DATASETS_DIR / "tilapia"
    kaggle_plan = [
        ("Fresh/Day 1/Eyes/1_Eyes", "eye", "Fresh", "kaggle_f_eye_1", "train"),
        ("Fresh/Day 1/Eyes/3_Eyes", "eye", "Fresh", "kaggle_f_eye_3", "train"),
        ("Fresh/Day 1/Eyes/5_Eyes", "eye", "Fresh", "kaggle_f_eye_5", "train"),
        ("Fresh/Day 1/Eyes/6_Eyes", "eye", "Fresh", "kaggle_f_eye_6", "train"),
        ("Fresh/Day 1/Eyes/4_Eyes", "eye", "Fresh", "kaggle_f_eye_4", "val"),
        ("Fresh/Day 1/Eyes/7_Eyes", "eye", "Fresh", "kaggle_f_eye_7", "test"),
        ("Fresh/Day 1/Gills/1_Gills_Day1", "gill", "Fresh", "kaggle_f_gill_1", "train"),
        ("Fresh/Day 1/Gills/2_Gills_Day1", "gill", "Fresh", "kaggle_f_gill_2", "train"),
        ("Fresh/Day 1/Gills/3_Gills_Day1", "gill", "Fresh", "kaggle_f_gill_3", "val"),
        ("NonFresh/Day 2/Eyes", "eye", "NonFresh", "kaggle_nf_eye_d2", "train"),
        ("NonFresh/Day 3/Eyes", "eye", "NonFresh", "kaggle_nf_eye_d3", "val"),
        ("NonFresh/Day 4/Eyes", "eye", "NonFresh", "kaggle_nf_eye_d4", "test"),
        ("NonFresh/Day 2/Gills", "gill", "NonFresh", "kaggle_nf_gill_d2", "train"),
        ("NonFresh/Day 3/Gills", "gill", "NonFresh", "kaggle_nf_gill_d3", "val"),
        ("NonFresh/Day 4/Gills", "gill", "NonFresh", "kaggle_nf_gill_d4", "test"),
    ]
    for rel_folder, region, freshness, gk, sp in kaggle_plan:
        for p in subsample(list_images(til / rel_folder), args.kaggle_cap_per_group):
            stage(p, region, freshness, gk, sp, "kaggle_tilapia")

    # 3. Local Batch 1 (balanced 1:1 mix or legacy flags)
    loc = DATASETS_DIR / "local_collection"
    if args.include_balanced_local:
        balanced_plan = [
            (loc / "android/day 1/eyes", "eye", "Fresh", None, "local_b1_day1_fresh"),
            (loc / "android/day 2/eyes", "eye", "Fresh", 30, "local_b1_day2_fresh"),
            (loc / "iphone_jpg/day_01/eyes", "eye", "Fresh", 60, "local_b1_day1_fresh"),
            (loc / "iphone_jpg/day_02/eyes", "eye", "Fresh", 40, "local_b1_day2_fresh"),
            (loc / "android/day 3/eyes", "eye", "NonFresh", None, "local_b1_day3_nonfresh"),
            (loc / "iphone_jpg/day_03/eyes", "eye", "NonFresh", None, "local_b1_day3_nonfresh"),
            (loc / "android/day 1/gills", "gill", "Fresh", None, "local_b1_day1_fresh"),
            (loc / "android/day 2/gills", "gill", "Fresh", 50, "local_b1_day2_fresh"),
            (loc / "iphone_jpg/day_01/gills", "gill", "Fresh", 75, "local_b1_day1_fresh"),
            (loc / "iphone_jpg/day_02/gills", "gill", "Fresh", 80, "local_b1_day2_fresh"),
            (loc / "android/day 3/gills", "gill", "NonFresh", None, "local_b1_day3_nonfresh"),
            (loc / "iphone_jpg/day_03/gills", "gill", "NonFresh", None, "local_b1_day3_nonfresh"),
        ]
        for folder, region, freshness, limit, src in balanced_plan:
            for p in subsample(list_images(folder), limit):
                stage(p, region, freshness, "local_batch_2026_11_21", "train", src)

        yolo_crop_dir = loc / "working/balanced_yolo_crops_2026-11-23"
        if yolo_crop_dir.exists():
            fresh_crops = [p for p in list_images(yolo_crop_dir) if p.name.startswith("b1_fresh_")]
            nonfresh_crops = [p for p in list_images(yolo_crop_dir) if p.name.startswith("b1_nonfresh_")]
            for p in subsample(fresh_crops, 80):
                stage(p, "eye", "Fresh", "local_batch_2026_11_21", "train", "local_b1_yolo_crop_fresh")
            for p in subsample(nonfresh_crops, 60):
                stage(p, "eye", "NonFresh", "local_batch_2026_11_21", "train", "local_b1_yolo_crop_nonfresh")
    elif args.include_local_fresh:
        local_fresh = [
            (loc / "android/day 1/eyes", "eye"),
            (loc / "android/day 1/gills", "gill"),
            (loc / "iphone_jpg/day_01/eyes", "eye"),
            (loc / "iphone_jpg/day_01/gills", "gill"),
        ]
        for folder, region in local_fresh:
            for p in subsample(list_images(folder), 60):
                stage(p, region, "Fresh", "local_batch_2026_11_21", "train", "local_day1_fresh")

    for nf_dir in args.local_nonfresh_dirs:
        nf_path = nf_dir if nf_dir.is_absolute() else (BASE_DIR / nf_dir)
        region = "gill" if "gill" in nf_path.name.lower() else "eye"
        for p in subsample(list_images(nf_path), 80):
            stage(p, region, "NonFresh", "local_batch_2026_11_21", "train", "local_nonfresh")

    # 4. Plug-and-play per-specimen local mini-batch (e.g. local_collection_v3/fish_1..fish_4)
    if args.local_specimen_batch is not None:
        batch_root = (
            args.local_specimen_batch
            if args.local_specimen_batch.is_absolute()
            else (BASE_DIR / args.local_specimen_batch)
        )
        if not batch_root.exists():
            parser.error(f"--local-specimen-batch directory not found: {batch_root}")
        val_set = {s.lower() for s in args.val_specimens}
        test_set = {s.lower() for s in args.test_specimens}
        for spec_dir in sorted(p for p in batch_root.iterdir() if p.is_dir()):
            spec_name = spec_dir.name.lower()
            if spec_name in test_set:
                sp = "test"
            elif spec_name in val_set:
                sp = "val"
            else:
                sp = "train"
            for img_path in list_images(spec_dir):
                rel_parts = img_path.relative_to(spec_dir).parts[:-1]
                freshness, region = _infer_label_and_region(rel_parts)
                if freshness is None or region is None:
                    continue
                stage(
                    img_path,
                    region,
                    freshness,
                    f"local_specimen_{batch_root.name}_{spec_name}",
                    sp,
                    f"local_specimen_{batch_root.name}",
                )

    # 5. Optional perceptual cross-split deduplication (test -> val -> train priority)
    dropped_cross_split = Counter()
    if args.perceptual_dedup > 0:
        thr = args.perceptual_dedup
        print(f"Running cross-split perceptual dHash deduplication (hamming <= {thr})...", flush=True)
        for item in candidates:
            item["dhash_pair"] = compute_dhash_pair(item["path"])

        kept = []
        split_order = {"test": 0, "val": 1, "train": 2}
        ordered = sorted(candidates, key=lambda x: split_order[x["split"]])
        accepted_hashes_by_split = {"test": [], "val": [], "train": []}

        for item in ordered:
            sp = item["split"]
            h0, h1 = item["dhash_pair"]
            # Check against already-accepted HIGHER-priority splits (so test & val stay disjoint, and train never leaks into val/test)
            other_splits = [s for s in ("test", "val") if split_order[s] < split_order[sp]]
            is_leak = False
            for osp in other_splits:
                for oh in accepted_hashes_by_split[osp]:
                    if (h0 ^ oh).bit_count() <= thr or (h1 ^ oh).bit_count() <= thr:
                        is_leak = True
                        break
                if is_leak:
                    break
            if is_leak:
                dropped_cross_split[(sp, item["label_source"])] += 1
                continue
            accepted_hashes_by_split[sp].append(h0)
            kept.append(item)

        print(f"Cross-split perceptual duplicates removed: {sum(dropped_cross_split.values())}")
        for k, v in sorted(dropped_cross_split.items()):
            print(f"  dropped {k}: {v}")
        candidates = kept

    rows = [
        {
            "image_path": item["image_path"],
            "region": item["region"],
            "freshness_label": item["freshness_label"],
            "label_source": item["label_source"],
            "group_key": item["group_key"],
            "split": item["split"],
        }
        for item in candidates
    ]

    out_path = args.output if args.output.is_absolute() else (BASE_DIR / args.output)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with out_path.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(
            f,
            fieldnames=["image_path", "region", "freshness_label", "label_source", "group_key", "split"],
        )
        writer.writeheader()
        writer.writerows(rows)

    counts = Counter((r["split"], r["freshness_label"], r["region"]) for r in rows)
    print(f"Wrote {len(rows)} deduplicated records to {out_path}")
    for k, v in sorted(counts.items()):
        print(f"  {k}: {v}")


if __name__ == "__main__":
    main()
