import os
import xml.etree.ElementTree as ET

# CONFIG: Update these paths
xml_folder = r'C:\Users\airis\OneDrive\Desktop\car_dataset\labels'   # folder with .xml files
output_folder = r'C:\Users\airis\OneDrive\Desktop\car_dataset\labels\train'  # folder to save .txt files
image_folder = r'C:\Users\airis\OneDrive\Desktop\car_dataset\images\train'   # folder with images

# Ensure output folder exists
os.makedirs(output_folder, exist_ok=True)

# Class mapping (example: car = 0)
class_map = {'car': 0}

def convert(xml_file):
    tree = ET.parse(xml_file)
    root = tree.getroot()

    image_filename = root.find('filename').text
    image_path = os.path.join(image_folder, image_filename)
    if not os.path.exists(image_path):
        print(f"⚠️ Image not found for: {image_filename}")
        return

    image_width = int(root.find('./size/width').text)
    image_height = int(root.find('./size/height').text)

    yolo_lines = []
    for obj in root.findall('object'):
        class_name = obj.find('name').text.lower()
        if class_name not in class_map:
            print(f"⚠️ Unknown class: {class_name}")
            continue

        label_id = class_map[class_name]

        xml_box = obj.find('bndbox')
        xmin = int(xml_box.find('xmin').text)
        ymin = int(xml_box.find('ymin').text)
        xmax = int(xml_box.find('xmax').text)
        ymax = int(xml_box.find('ymax').text)

        x_center = ((xmin + xmax) / 2) / image_width
        y_center = ((ymin + ymax) / 2) / image_height
        box_width = (xmax - xmin) / image_width
        box_height = (ymax - ymin) / image_height

        yolo_lines.append(f"{label_id} {x_center:.6f} {y_center:.6f} {box_width:.6f} {box_height:.6f}")

    txt_filename = os.path.splitext(os.path.basename(xml_file))[0] + ".txt"
    with open(os.path.join(output_folder, txt_filename), "w") as f:
        f.write("\n".join(yolo_lines))

# Convert all XML files
for file in os.listdir(xml_folder):
    if file.endswith(".xml"):
        convert(os.path.join(xml_folder, file))

print("Conversion complete!")
