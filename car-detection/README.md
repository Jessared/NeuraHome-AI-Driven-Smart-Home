# Car detection

- `webcam.py`: webcam detection with Firebase integration.
- `voc_to_yolo.py`: Pascal VOC to YOLO annotation conversion.
- `car_dataset/`: dataset configuration, labels, training outputs, and model files.
- `dataset-archives/`: 22 ZIP archives containing the 331 original images, including training-output images. Some larger weights are stored as numbered parts next to their original paths.

## Restore the assets

From this folder, run:

```bash
python restore_assets.py
```

This extracts the images and rejoins the split weights, checking their SHA-256 hashes. The default trained weight is `car_dataset/runs/detect/train8/weights/best.pt`. Local credential files, machine-specific paths, and two generated dataset caches are not committed.

## Run the detector

Install the dependencies in `requirements.txt`. Set `GOOGLE_APPLICATION_CREDENTIALS` to a local service-account file and set `FIREBASE_STORAGE_BUCKET` and `FIREBASE_DATABASE_URL` for your own Firebase project. Set `NEURAHOME_YOLO_WEIGHTS` to use another weights file, or `NEURAHOME_CAMERA_INDEX` to switch cameras (default: `1`). Only load model files from a source you trust. The detector was not run as part of this import.

[Original Car Detection files on Drive](https://drive.google.com/drive/folders/1E7FdR_K66Y6Gc7svlPR6snPmIzEm6o-e)
