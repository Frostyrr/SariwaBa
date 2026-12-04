# SariwaBa Defense Questions and Answers

Updated 4 December 2026. This guide describes the active configuration: four-category Model A (`validator-4d82d069aac2`, threshold `0.85`, Epoch 8), leak-free v3 Model B (`sariwaba_mobilenetv3_best.pth`, Epoch 7, `RT-02`), and Day 3 Model C (`sariwaba_eye_detector.pt`, YOLOv8n).

## How confidence is calculated

| Model | Where its score comes from | What the app does with it |
| --- | --- | --- |
| **A Photo checker** (`MobileNetV3-Small`) | Outputs four raw scores (logits) for `eye`, `gill`, `unsupported`, and `whole_tilapia`. Softmax converts them into scores between `0` and `1` summing to `1.0`. The largest score is the selected category's confidence. | Requires a minimum calibrated confidence of **`0.85`** (otherwise returns `CONTENT_UNCERTAIN`). Confident `whole_tilapia` uploads trigger `WHOLE_TILAPIA_CLOSE_UP_REQUIRED` (or automatic YOLO eye-crop proposals), and region mismatches (`eye` vs. `gill`) return `REGION_MISMATCH`. |
| **B Freshness classifier** (`MobileNetV3-Small`) | Outputs two raw scores (logits). Softmax converts them into `Fresh` and `Not Fresh` scores summing to `1.0`. The larger score becomes the prediction confidence. | Runs **only after** Model A accepts the image. Returns the winning label (`Fresh` or `Not Fresh`) and its Softmax score without a separate minimum cutoff. |
| **C YOLO eye finder** (`YOLOv8n`) | Scores each predicted bounding box (`fish` or `eye`) independently; box scores do not sum across the image. | Filters `eye` boxes at a minimum confidence of **`0.25`**, expands each eye box by **`2.5x`** (`padded_crop`), and validates proposed crops with Model A before offering them to the user. |

**What does 93% Fresh mean?** Model B's Softmax layer gave `Fresh` a score of `0.93` (`93%`) and `Not Fresh` `0.07` (`7%`) for that single image. It reflects how strongly the classifier favored `Fresh`, not a calibrated laboratory guarantee that `93%` of such fish are safe or fresh. System accuracy is measured separately across labeled test sets.

**Do you average the three confidence scores?** No. Each model answers a different question: Model C locates the eye, Model A verifies the photo type/region, and Model B classifies freshness from the verified close-up.

**Why are the cutoffs different (`0.85` vs. `0.25`)?** Model A's `0.85` threshold was calibrated on validation images to achieve a `0.0%` false-accept rate on unsupported objects. YOLO's `0.25` cutoff filters candidate eye boxes before Model A double-checks the resulting crop. Neither cutoff is an accuracy score.

## Questions the panel may ask

**Why use eyes and gills?** Postharvest spoilage cues—corneal cloudiness, sunken eyes, and gill discoloration from bright red to brownish/pale—are concentrated in those regions. Whole-fish uploads use Model C (YOLO) to automatically crop the eye for the same freshness classifier, which is also practical when small tilapia have opercula too tight to open non-destructively.

**Why separate the models?** Separating input validation (Model A), eye localization (Model C), and freshness classification (Model B) lets the app give specific user feedback (`UNSUPPORTED_IMAGE`, `REGION_MISMATCH`, `WHOLE_TILAPIA_CLOSE_UP_REQUIRED`) and lets us audit, calibrate, or retrain each stage independently.

**How did you train the models? Are they overfit or underfit?**
- **Transfer learning (partial fine-tuning):** Models A and B started from ImageNet-pretrained `MobileNetV3-Small`, keeping early edge/color blocks (`0–3`) frozen and fine-tuning blocks `4–12` (`lr = 2e-4`) plus the classification head (`lr = 1e-3`) with augmentations, label smoothing, and validation best-epoch selection. Model C fine-tuned `YOLOv8n` on Roboflow `fish` and `eye` boxes.
- **Fit status:**
  - **Model B** shows a **strong, leak-free fit**: `98.32%` validation (including unseen `fish_3_blacktray`), **`98.46%`** leak-free held-out test (`384/390`, `99.07%` Not Fresh recall, zero cross-split `dHash <= 6` duplicates), **`95.38%`** confident end-to-end on unseen Batch 2 red-tray whole fish (`165/173`), and on 100% unseen local specimen **`fish_4_silvertray`**: **`98.68%`** eyes (`151` gated), **`90.28%`** exposed gills (`247` confident, `149/149 = 100%` Not Fresh), and **`100.00%`** whole-fish $\rightarrow$ YOLO (`149/149`).
  - **Model A** shows a **strong operational fit**: `0.9804` val Macro-F1, **`0.0%` unsupported false accepts (`0/72` test incl. `10` unseen `blue_objects`)**, **`0/98`** red-cloth/red-tray/blue-object hard-negative false accepts, **`87.38%`** test eye acceptance, **`96.97%`** test gill acceptance, and **`96.8%–99.3%`** acceptance on unseen `fish_4`.
  - **Model C** generalizes strongly on unseen Batch 2 whole fish (**`95.39%` eye `mAP50`**, **`98.93%` valid eye-crop coverage `185/187`**) and unseen `fish_4` (**`98.03%` valid coverage `149/152`**).

**How did you split the data and track spoilage?**
- **Batch 1 (`local_collection`):** Bought fresh Day 1, refrigerated overnight (Day 2 Fresh), then unrefrigerated in an ambient bucket (Day 3 Not Fresh; Day 5 extreme putrefaction kept strictly as an out-of-distribution stress test).
- **Batch 2 (`local_collection_v2`):** Three small red-tray market tilapia (`187` whole-fish photos across Day 1 Fresh & Day 3 Not Fresh; gills omitted due to small opercula). Kept **100% held out from Model B and Model C training/validation**.
- **Batch 3 (`local_collection_v3`, added Dec 4 after post-defense audit):** Four market tilapia across three plain trays (`fish_1_silvertray`, `fish_2_bluetray`, `fish_3_blacktray`, `fish_4_silvertray`), indoor + outdoor lighting, Android + iPhone, fork-opened gills in both Day 1 Fresh (`763` photos) and Day 3 Morning Not Fresh (`1,025` photos, ~44h unchilled). Split strictly by specimen: `fish_1` + `fish_2` in `train`, `fish_3` in Model B `val`, and **`fish_4_silvertray` kept 100% unseen** as an independent local eye + gill + whole-fish test specimen. Cross-split perceptual `dHash <= 6` deduplication also removed `908` near-duplicate public frames before retraining.

**Did you use confusion matrices?** Yes—up-to-date confusion matrices for all active models are saved in `backend/ml/results/active_2026-12-04/` (and `active_2026-11-25/` for Model C):
- **Model A (`289` held-out test photos incl. `10` unseen `blue_objects`):** **`0/72` (`0.0%`)** unsupported false accepts, **`87.38%`** eye acceptance, **`96.97%`** gill acceptance.
- **Model B (`390` leak-free held-out test photos):** **`172/176` (`97.7%`)** `Fresh` and **`212/214` (`99.1%`)** `Not Fresh` (**`98.46%`** overall).
- **Unseen Local Specimen `fish_4_silvertray`:** Eyes **`98.68%`** (`64/66` Fresh, `85/85` Not Fresh); Gills **`90.28%`** conf (`74/98` Fresh, `149/149` Not Fresh); Whole $\rightarrow$ YOLO **`100.00%`** (`59/59` Fresh, `90/90` Not Fresh).
- **Unseen Batch 2 Red-Tray (`173` confident whole-fish $\rightarrow$ YOLO eye crops):** **`70/70` (`100.0%`)** Day 1 `Fresh` and **`95/103` (`92.2%`)** Day 3 `Not Fresh` (**`95.38%`** overall).
- **Model C (`187` unseen Batch 2 whole-fish photos at runtime `conf = 0.25`):** Matched **`178/186` (`95.7%`)** annotated eyes (`95.39%` eye `mAP50`).

**How many epochs did the active models train?** Active Model A trained for `10` epochs and selected **Epoch 8** (`val_macro_f1 = 0.9804`). Active Model B trained for `10` epochs and selected **Epoch 7** (`val_macro_f1 = 0.9832`). Active Model C trained for `15` epochs (resuming from Epoch 9 with batch size `8` after a GPU memory interruption).

**Can the app certify that a fish is safe to eat?** No. SariwaBa provides a non-destructive **preliminary visual freshness screening** based on external eye and gill appearance; it cannot detect internal bacterial load, parasites, or chemical spoilage, as stated in the app's disclaimer.

## Evidence and implementation

- [Latest confusion matrices & JSON metrics (`active_2026-11-25`)](../../../backend/ml/results/active_2026-11-25/)
- [Training runs, equipment, storage protocol, and test counts](../evaluation/model-training-and-test-record.md)
- [Historical training & evaluation session log](../training/historical-session-log.md)
- [Model A scoring and input rules](../../../backend/ml/validator.py)
- [Model B confidence calculation](../../../backend/ml/predict.py)
- [YOLO crop proposal code](../../../backend/ml/eye_proposals.py)
- [API response and scan flow](../../../backend/classification/views.py)
