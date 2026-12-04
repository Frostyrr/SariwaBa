# Manual Eye/Gill Defense Scan Test Sheet

Updated 4 December 2026 using the Django multipart upload endpoint (`/api/v1/classify/`) against the active Dec 4 checkpoints (`validator-4d82d069aac2` at `0.85` acceptance threshold and leak-free v3 `sariwaba_mobilenetv3_best.pth`, Epoch 7) in an isolated in-memory database.

## Summary & Scope Note

Compared with the earlier November runs, all everyday inanimate objects (`0/8`), opposite-region mismatches (`0/10`), uncropped whole fish (`0/10`), and wrong fish regions (`0/10`) are **100% blocked (`422`)**, while valid Eye acceptance rose from `3/5` to **`4/5`** (`6/10` total across Eye + Gill challenge files):

| Expected input | Requests | Reached freshness (Model B) | Returned `200` freshness label |
| --- | ---: | ---: | ---: |
| Eye with `eye` selected | 5 | 4 | 4 |
| Gill with `gill` selected | 5 | 2 | 2 |
| Eye or gill with opposite selection (`REGION_MISMATCH` / gate) | 10 | 0 | 0 |
| Everyday inanimate objects (`unrelated1–4`, both modes) | 8 | 0 | 0 |
| Close-up biological eyes of non-tilapia (`unrelated5.png` mammal eye & `testing_other_fish1,3,5.png` non-tilapia eyes, `eye` mode) | 4 | 4 | 4 |
| Other fish species (`2,4` + all `5` in `gill` mode), wrong fish regions (`1–5`), and challenge whole fish (`1–5`) | 28 | 0 | 0 |

**Important defense note (`species_verified: false`):** Model A verifies **anatomical region** (`eye` vs. `gill` vs. `whole_tilapia` vs. non-eye/gill `unsupported`). Inanimate objects, wrong body parts, uncropped whole fish, and mismatched regions were **100% blocked**. Accepted macro non-tilapia eye close-ups illustrate why the API explicitly returns `"region_verified": true, "species_verified": false` rather than claiming independent species identification.

For a live demo rehearsal, reliable sample files in `backend/ml/challenge_images/` include:
- **Valid Eye (`200`):** `testing_eye2.png` (Not Fresh `94.9%`), `testing_eye3.png` (Fresh `97.8%`), `testing_eye4.png` (Fresh `75.5%`), `testing_eye5.png` (Fresh `98.0%`) — select `eye`
- **Valid Gill (`200`):** `testing_gills2.png` (Not Fresh `65.3%`), `testing_gills5.png` (Not Fresh `93.2%`), or any fresh/spoiled gill in `backend/datasets/local_collection_v3/fish_4_silvertray/` — select `gill`
- **Region Mismatch (`422`):** `testing_eye3.png` with `gill` selected, or `testing_gills2.png` with `eye` selected
- **Unsupported Object (`422`):** `unrelated1.png` – `unrelated4.png`, or any file in `hard_negatives/red_cloth/`, `red_objects_on_the_same_tray/`, or `blue_objects/`
- **Whole Tilapia $\rightarrow$ Auto Eye Crop (`/api/v1/classify/eye-proposals/`):** Any whole-fish photo in `backend/datasets/local_collection_v3/fish_4_silvertray/` or `local_collection_v2/` (Fresh or Not Fresh)

*(Full Dec 4 60-request JSON log saved in `backend/ml/results/active_2026-12-04/dec04_summary.json`.)*

## Request Log (`60` Challenge Requests — 25 November 2026)

| Category | Photo | Selection | HTTP | Model B ran | Outcome |
| --- | --- | --- | ---: | --- | --- |
| eye | testing_eye1.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| eye | testing_eye1.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| eye | testing_eye2.png | eye | 422 | No | CONTENT_UNCERTAIN |
| eye | testing_eye2.png | gill | 422 | No | CONTENT_UNCERTAIN |
| eye | testing_eye3.png | eye | 200 | Yes | Fresh (98.7%) |
| eye | testing_eye3.png | gill | 422 | No | REGION_MISMATCH |
| eye | testing_eye4.png | eye | 200 | Yes | Fresh (86.5%) |
| eye | testing_eye4.png | gill | 422 | No | REGION_MISMATCH |
| eye | testing_eye5.png | eye | 200 | Yes | Fresh (97.8%) |
| eye | testing_eye5.png | gill | 422 | No | REGION_MISMATCH |
| gill | testing_gills1.png | eye | 422 | No | REGION_MISMATCH |
| gill | testing_gills1.png | gill | 200 | Yes | Fresh (62.6%) |
| gill | testing_gills2.png | eye | 422 | No | REGION_MISMATCH |
| gill | testing_gills2.png | gill | 200 | Yes | Fresh (71.8%) |
| gill | testing_gills3.png | eye | 422 | No | CONTENT_UNCERTAIN |
| gill | testing_gills3.png | gill | 422 | No | CONTENT_UNCERTAIN |
| gill | testing_gills4.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| gill | testing_gills4.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| gill | testing_gills5.png | eye | 422 | No | REGION_MISMATCH |
| gill | testing_gills5.png | gill | 200 | Yes | Not Fresh (87.4%) |
| other_fish_species | testing_other_fish1.png | eye | 422 | No | CONTENT_UNCERTAIN |
| other_fish_species | testing_other_fish1.png | gill | 422 | No | CONTENT_UNCERTAIN |
| other_fish_species | testing_other_fish2.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| other_fish_species | testing_other_fish2.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| other_fish_species | testing_other_fish3.png | eye | 422 | No | CONTENT_UNCERTAIN |
| other_fish_species | testing_other_fish3.png | gill | 422 | No | CONTENT_UNCERTAIN |
| other_fish_species | testing_other_fish4.png | eye | 422 | No | CONTENT_UNCERTAIN |
| other_fish_species | testing_other_fish4.png | gill | 422 | No | CONTENT_UNCERTAIN |
| other_fish_species | testing_other_fish5.png | eye | 200 | Yes | Fresh (97.6%) |
| other_fish_species | testing_other_fish5.png | gill | 422 | No | REGION_MISMATCH |
| unrelated_objects | unrelated1.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| unrelated_objects | unrelated1.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| unrelated_objects | unrelated2.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| unrelated_objects | unrelated2.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| unrelated_objects | unrelated3.png | eye | 422 | No | CONTENT_UNCERTAIN |
| unrelated_objects | unrelated3.png | gill | 422 | No | CONTENT_UNCERTAIN |
| unrelated_objects | unrelated4.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| unrelated_objects | unrelated4.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| unrelated_objects | unrelated5.png | eye | 200 | Yes | Fresh (58.6%) |
| unrelated_objects | unrelated5.png | gill | 422 | No | REGION_MISMATCH |
| whole_fish | whole_fish1.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| whole_fish | whole_fish1.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| whole_fish | whole_fish2.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| whole_fish | whole_fish2.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| whole_fish | whole_fish3.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| whole_fish | whole_fish3.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| whole_fish | whole_fish4.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| whole_fish | whole_fish4.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| whole_fish | whole_fish5.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| whole_fish | whole_fish5.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| wrong_fish_regions | wrong_region1.png | eye | 422 | No | CONTENT_UNCERTAIN |
| wrong_fish_regions | wrong_region1.png | gill | 422 | No | CONTENT_UNCERTAIN |
| wrong_fish_regions | wrong_region2.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| wrong_fish_regions | wrong_region2.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| wrong_fish_regions | wrong_region3.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| wrong_fish_regions | wrong_region3.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| wrong_fish_regions | wrong_region4.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| wrong_fish_regions | wrong_region4.png | gill | 422 | No | UNSUPPORTED_IMAGE |
| wrong_fish_regions | wrong_region5.png | eye | 422 | No | UNSUPPORTED_IMAGE |
| wrong_fish_regions | wrong_region5.png | gill | 422 | No | UNSUPPORTED_IMAGE |
