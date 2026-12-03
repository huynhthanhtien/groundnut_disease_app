# YOLOv8 Training & Android Deployment Pipeline

Dự án huấn luyện mô hình nhận diện bệnh hại trên cây trồng / đối tượng bằng YOLOv8 và xuất sang định dạng **TensorFlow Lite (TFLite)** để chạy trực tiếp trên ứng dụng Android.

---

## 1. Cài đặt môi trường

```bash
pip install -r requirements.txt
```

---

## 2. Quy trình thực hiện

### Bước 1: Huấn luyện mô hình (Training)
Chạy script `train.py` để train mô hình `yolov8n` (bản nhẹ, tối ưu cho mobile):
```bash
python scripts/train.py --model yolov8n.pt --epochs 100 --batch 16 --imgsz 640 --device 0
```
> Trọng số tốt nhất sẽ tự động được lưu tại `runs/train/exp_groundnut_v1/weights/best.pt`.

---

### Bước 2: Đánh giá mô hình (Evaluation)
Đánh giá trên tập `test`:
```bash
python scripts/val.py --weights runs/train/exp_groundnut_v1/weights/best.pt --split test
```

---

### Bước 3: Xuất mô hình sang TFLite cho Android (Export)
Xuất mô hình sang dạng TFLite Float16 (tối ưu dung lượng và tốc độ trên Android):
```bash
python scripts/export.py --weights runs/train/exp_groundnut_v1/weights/best.pt --format tflite --half
```
File model TFLite xuất ra sẽ được chuyển vào thư mục [`exports/`](exports/).

---

### Bước 4: Kiểm thử suy luận với TFLite
```bash
python scripts/verify_tflite.py --model exports/best_saved_model/best_float16.tflite --source data/test/images
```

---

## 3. Tích hợp vào ứng dụng Android
1. Copy file `.tflite` từ thư mục `exports/` vào thư mục `app/src/main/assets/` của project Android Studio.
2. Copy file `exports/labels.txt` vào `app/src/main/assets/labels.txt`.
3. Cấu hình input size `640x640` và nạp model thông qua TensorFlow Lite Task Vision hoặc Interpreter.
