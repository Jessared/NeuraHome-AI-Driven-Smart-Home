# Car detection

`webcam.py` runs the webcam detector. `voc_to_yolo.py` converts Pascal VOC annotations to YOLO format. This source import has not been run or tested.

The detector reads `GOOGLE_APPLICATION_CREDENTIALS`, `FIREBASE_STORAGE_BUCKET`, and `FIREBASE_DATABASE_URL` from your local environment. Do not commit a service-account file. `NEURAHOME_YOLO_WEIGHTS` can point to a local model file; the original project used `car_dataset/runs/detect/train8/weights/best.pt`. Set `NEURAHOME_CAMERA_INDEX` to select another camera (default: `1`).

[Original Car Detection files on Drive](https://drive.google.com/drive/folders/1E7FdR_K66Y6Gc7svlPR6snPmIzEm6o-e)
