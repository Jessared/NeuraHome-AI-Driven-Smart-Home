import cv2
import datetime
import os
import time
import threading
import tkinter as tk
from tkinter import messagebox
from PIL import Image, ImageTk
from ultralytics import YOLO
import firebase_admin
from firebase_admin import credentials, storage, db

# === Configurations ===
FIREBASE_CRED_PATH = os.environ["GOOGLE_APPLICATION_CREDENTIALS"]
FIREBASE_BUCKET = os.environ["FIREBASE_STORAGE_BUCKET"]
FIREBASE_DB = os.environ["FIREBASE_DATABASE_URL"]
CONFIDENCE_THRESHOLD = 0.5
DETECTION_COOLDOWN = 10  # seconds
NO_CAR_TIMEOUT = 5       # seconds

# === Firebase Setup ===
cred = credentials.Certificate(FIREBASE_CRED_PATH)
firebase_admin.initialize_app(cred, {
    'storageBucket': FIREBASE_BUCKET,
    'databaseURL': FIREBASE_DB
})
bucket = storage.bucket()

# === YOLOv8 Load ===
model = YOLO(os.environ.get("NEURAHOME_YOLO_WEIGHTS", os.path.join(os.path.dirname(__file__), "car_dataset", "runs", "detect", "train8", "weights", "best.pt")))

# === Webcam Setup ===
cam = cv2.VideoCapture(int(os.environ.get("NEURAHOME_CAMERA_INDEX", "1")))
if not cam.isOpened():
    raise Exception("❌ Cannot access webcam.")

# === State ===
last_auto_upload = 0
last_car_seen = 0
gate_open = False

def send_gate_command(command):
    try:
        db.reference("commands").set(command)
        print(f"🚪 Sent to Firebase: {command}")
    except Exception as e:
        print(f"❌ Failed to send command: {e}")

def upload_to_firebase(image_path, label, confidence, source="webcam"):
    try:
        timestamp = datetime.datetime.now().strftime("%Y%m%d_%H%M%S")
        blob_path = f"user_uploads/car_detection/{label}_{timestamp}.jpg"
        blob = bucket.blob(blob_path)
        blob.upload_from_filename(image_path)
        blob.make_public()
        os.remove(image_path)

        image_url = blob.public_url

        db.reference("logs").child(timestamp).set({
            "label": label,
            "confidence": round(confidence, 2),
            "image_url": image_url,
            "source": source,
            "time": timestamp
        })

        print(f"✅ Uploaded and logged: {image_url}")
        return image_url
    except Exception as e:
        print(f"❌ Upload failed: {e}")
        return None

def manual_capture():
    ret, frame = cam.read()
    if not ret:
        messagebox.showerror("Error", "❌ Failed to capture image.")
        return
    frame = cv2.flip(frame, 1)
    filename = f"manual_{datetime.datetime.now().strftime('%Y%m%d_%H%M%S')}.jpg"
    cv2.imwrite(filename, frame)
    url = upload_to_firebase(filename, "manual", 1.0, "manual_button")
    if url:
        messagebox.showinfo("Upload Success", f"✅ Manual upload successful!\n{url}")

def update_frame():
    global last_auto_upload, last_car_seen, gate_open

    try:
        ret, frame = cam.read()
        if not ret:
            print("⚠ Camera read failed.")
            return

        frame = cv2.flip(frame, 1)
        results = model(frame, verbose=False)[0]

        car_found = False
        highest_conf = 0

        for box in results.boxes:
            cls_id = int(box.cls[0])
            label = results.names[cls_id]
            conf = float(box.conf[0])

            if label == "car" and conf > CONFIDENCE_THRESHOLD:
                x1, y1, x2, y2 = map(int, box.xyxy[0])
                cv2.rectangle(frame, (x1, y1), (x2, y2), (0, 255, 0), 2)
                cv2.putText(frame, f"{label} {conf:.2f}", (x1, y1 - 10),
                            cv2.FONT_HERSHEY_SIMPLEX, 0.6, (0, 255, 0), 2)
                car_found = True
                if conf > highest_conf:
                    highest_conf = conf

        now = time.time()
        if car_found:
            last_car_seen = now
            if not gate_open:
                send_gate_command("gate open")
                gate_open = True

            if now - last_auto_upload > DETECTION_COOLDOWN:
                filename = f"auto_{datetime.datetime.now().strftime('%Y%m%d_%H%M%S')}.jpg"
                cv2.imwrite(filename, frame)
                threading.Thread(target=upload_to_firebase, args=(filename, "car", highest_conf)).start()
                last_auto_upload = now

        elif gate_open and (now - last_car_seen > NO_CAR_TIMEOUT):
            send_gate_command("gate close")
            gate_open = False

        # Overlay info
        cv2.putText(frame, f"Time: {datetime.datetime.now().strftime('%H:%M:%S')}", (10, 25),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 0), 2)
        cv2.putText(frame, f"Gate: {'OPEN' if gate_open else 'CLOSED'}", (10, 50),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.6, (0, 255, 255), 2)

        rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
        img = Image.fromarray(rgb)
        imgtk = ImageTk.PhotoImage(image=img)
        video_label.imgtk = imgtk
        video_label.configure(image=imgtk)

    except Exception as e:
        print(f"❌ Error in update_frame: {e}")

    video_label.after(10, update_frame)

# === GUI ===
root = tk.Tk()
root.title("NeuraHome - Smart Car Detection")
root.geometry("760x600")

video_label = tk.Label(root)
video_label.pack()

manual_btn = tk.Button(root, text="📸 Manual Capture", font=("Arial", 14), command=manual_capture)
manual_btn.pack(pady=10)

# === Start ===
update_frame()
root.mainloop()
cam.release()
cv2.destroyAllWindows()
