# PeanutScan — Tài liệu dự án

Hệ thống phát hiện 6 loại bệnh trên cây lạc (đậu phộng) từ ảnh chụp lá, chạy hoàn toàn trên
điện thoại Android — không cần internet. Gồm hai phần: pipeline huấn luyện YOLOv8 bằng Python,
và ứng dụng Flutter tự giải mã kết quả model bằng Dart.

| Chỉ số | Giá trị |
| --- | --- |
| mAP50 / mAP50-95 | 0.942 / 0.752 |
| Dữ liệu | 1 038 ảnh (824 train / 93 val / 121 test) |
| Model triển khai | `best.tflite` — FP32, 12 MB |
| Số lớp bệnh | 6 (ảnh vào 640×640) |

---

## Mục lục

1. [Tổng quan](#1-tổng-quan)
2. [Luồng xử lý](#2-luồng-xử-lý)
3. [Phần 1 · Pipeline huấn luyện](#3-phần-1--pipeline-huấn-luyện)
4. [Phần 2 · Ứng dụng Flutter](#4-phần-2--ứng-dụng-flutter)
5. [Giao ước model](#5-giao-ước-model)
6. [Build & chạy](#6-build--chạy)
7. [Kiểm thử](#7-kiểm-thử)
8. [Bẫy đã gặp](#8-bẫy-đã-gặp)
9. [Hạn chế hiện tại](#9-hạn-chế-hiện-tại)

---

## 1. Tổng quan

Dự án nằm ở hai thư mục ngang cấp trong `/mnt/data/1_Projects/`:

| Thư mục | Vai trò | Ngôn ngữ |
| --- | --- | --- |
| `android_Computer-vision/` | Pipeline dữ liệu & huấn luyện: tập ảnh Roboflow, script train/val/export/verify, trọng số và model đã export. | Python (Ultralytics) |
| `groundnut_disease_app/` | Ứng dụng Android: chụp/chọn ảnh, chạy suy luận on-device, hiển thị chẩn đoán và hướng xử lý. | Dart (Flutter) |

> **Điểm nối duy nhất giữa hai phần:** file model `exports/best.tflite` và file nhãn
> `exports/labels.txt` được copy sang `groundnut_disease_app/assets/models/`.
> Thứ tự 6 dòng trong `labels.txt` phải khớp đúng thứ tự lớp trong `data/data.yaml`,
> vì app chỉ ánh xạ theo chỉ số.

### Sáu lớp bệnh

Tên lớp giữ nguyên như trong tập dữ liệu gốc (kể cả lỗi chính tả `grondnut` và cách viết hoa
không nhất quán) — đổi tên sẽ làm lệch ánh xạ nhãn.

| # | Tên lớp (trong model) | Tác nhân gây bệnh |
| --- | --- | --- |
| 0 | `Black Fungus Pod` | *Aspergillus niger* |
| 1 | `Early and Late leaf spot` | *Cercospora arachidicola* / *Nothopassalora personata* |
| 2 | `Fungus leaf` | Nấm lá (chưa định danh cụ thể) |
| 3 | `Rust-Leaf` | *Puccinia arachidis* |
| 4 | `black fungus-grondnut` | *Aspergillus niger* (thối gốc/quả) |
| 5 | `brown Fungus Pod` | *Fusarium spp.* |

---

## 2. Luồng xử lý

Từ ảnh người dùng chụp đến khung bao hiển thị trên màn hình — toàn bộ chạy trong tiến trình app:

```
01 Lấy ảnh        image_picker mở camera/thư viện → JPEG bytes
       ↓
02 Tiền xử lý     letterbox 640×640 (đệm xám 114) → chuẩn hóa [0,1] → tensor NCHW
       ↓
03 Suy luận       tflite_flutter gọi interpreter.run() → tensor thô, chưa lọc
       ↓
04 Giải mã + NMS  lọc conf 0.25 → cxcywh→xyxy → khử trùng lặp IoU 0.45
       ↓
05 Hiển thị       quy đổi tọa độ về ảnh gốc → vẽ khung bao + chẩn đoán + hướng xử lý
```

> Model export **không kèm NMS**. Toàn bộ khâu giải mã đầu ra và khử trùng lặp khung bao được
> viết tay bằng Dart trong `yolo_postprocess.dart` và `nms.dart` — đây là phần dễ sai nhất,
> nên có test đối chiếu riêng với Python (xem [mục 7](#7-kiểm-thử)).

---

## 3. Phần 1 · Pipeline huấn luyện

Thư mục `android_Computer-vision/`. Bốn script chạy tuần tự, mỗi script bọc một lệnh của
thư viện Ultralytics.

### Script

| File | Nhiệm vụ |
| --- | --- |
| `scripts/train.py` | Nạp checkpoint `yolov8n.pt`, huấn luyện theo `data/data.yaml`, lưu trọng số tốt nhất ra `<project>/<name>/weights/best.pt`. Tham số CLI: `--model --data --epochs --batch --imgsz --device --project --name`. |
| `scripts/val.py` | Chạy `model.val()` trên tập `--split` (`val` hoặc `test`), in ra mAP50 và mAP50-95. |
| `scripts/export.py` | Xuất model sang `tflite`/`onnx`/`ncnn` rồi copy kết quả vào `exports/`. Cờ `--quantize` nhận `none` (FP32, dùng cho app), `w8a32`, `w8a16`, `8`. |
| `scripts/verify_tflite.py` | Chạy thử `model.predict()` trên model đã export để kiểm tra nhanh. **Lưu ý:** chỉ kiểm bằng runtime Python, không phát hiện được lỗi tương thích phía Android. |

### Dữ liệu & cấu hình

| Đường dẫn | Nội dung |
| --- | --- |
| `data/data.yaml` | Khai báo đường dẫn 3 tập, số lớp `nc: 6` và danh sách tên lớp. Nguồn chân lý cho thứ tự nhãn. |
| `data/{train,valid,test}/` | Ảnh 640×640 (Roboflow đã resize) kèm nhãn YOLO: mỗi dòng là `class cx cy w h` đã chuẩn hóa. |
| `data/*/labels.cache` | Cache do Ultralytics sinh. Xóa đi sau khi sửa nhãn, nếu không train sẽ âm thầm dùng nhãn cũ. |
| `configs/hyp.custom.yaml` | Bộ siêu tham số đã tinh chỉnh. Hiện **chưa** nối vào argparse của `train.py` — muốn dùng phải truyền thẳng vào `model.train()`. |
| `requirements.txt` | `ultralytics`, `torch`, `opencv-python`, `onnx`… |
| `notebooks/inference_demo.ipynb` | Notebook thử nghiệm suy luận tương tác. |

### Kết quả sinh ra

| Đường dẫn | Nội dung |
| --- | --- |
| `runs/detect/runs/train/exp_groundnut_v1/` | Thư mục thật của lần train đã chạy (khác đường dẫn mà cờ `--project` gợi ý). Chứa `weights/best.pt`, `results.csv`, ma trận nhầm lẫn, các đường cong P/R/F1. |
| `exports/best.tflite` | **Model đang dùng trong app** — FP32, 12 MB. |
| `exports/best_w8a32.tflite` | Bản lượng tử hóa 3.2 MB. Chạy tốt trên Python nhưng **lỗi trên Android** (xem [mục 8](#8-bẫy-đã-gặp)). |
| `exports/labels.txt` | 6 dòng tên lớp, mỗi dòng một tên, đúng thứ tự chỉ số. |

### Kết quả huấn luyện

100 epoch, batch 16, ảnh 640px, khởi tạo từ `yolov8n.pt`, tổng thời gian ~15 phút.
Chỉ số ở epoch cuối:

| Precision | Recall | mAP50 | mAP50-95 |
| --- | --- | --- | --- |
| 0.873 | 0.926 | 0.942 | 0.752 |

---

## 4. Phần 2 · Ứng dụng Flutter

Thư mục `groundnut_disease_app/`. Bốn màn hình, tiếng Việt, thiết kế Material 3 thao tác một tay.

### Điểm vào & nền tảng

| File | Nhiệm vụ |
| --- | --- |
| `lib/main.dart` | Khởi động app, dựng `MaterialApp`, nạp theme và đặt `HomeScreen` làm màn hình đầu. |
| `lib/theme/app_colors.dart` | Bảng màu toàn app (xanh sage chủ đạo, hổ phách cảnh báo). Kèm `Severity` và hàm `severityFor()` suy ra mức độ Nhẹ/Trung bình/Nặng từ độ tin cậy. |
| `lib/data/disease_info.dart` | Tra cứu tĩnh cho 6 lớp: tên khoa học và các bước xử lý tiếng Việt hiển thị ở màn Cách xử lý. |

### Lõi suy luận — phần quan trọng nhất

| File | Nhiệm vụ |
| --- | --- |
| `lib/services/yolo_model_service.dart` | Singleton điều phối toàn bộ: nạp `Interpreter` từ asset một lần, gọi `allocateTensors()`, đọc kích thước tensor đầu ra, chạy `run()`, trả về `InferenceResult` (danh sách phát hiện + kích thước ảnh gốc). |
| `lib/services/image_preprocessor.dart` | Letterbox ảnh bất kỳ về 640×640 (giữ tỉ lệ, đệm xám 114 như Ultralytics), chuẩn hóa [0,1], dựng tensor **NCHW**. Đồng thời ghi lại hệ số co và lề đệm để sau này quy đổi ngược tọa độ khung bao. |
| `lib/services/yolo_postprocess.dart` | Giải mã tensor thô `[1,10,8400]`: với mỗi anchor lấy lớp có điểm cao nhất, lọc ngưỡng 0.25, đổi `cx,cy,w,h` → `x1,y1,x2,y2`, gọi NMS, rồi bỏ letterbox để đưa tọa độ về ảnh gốc. |
| `lib/utils/nms.dart` | Non-Maximum Suppression tham lam theo từng lớp, ngưỡng IoU 0.45. Tách riêng để dễ viết unit test. |

### Mô hình dữ liệu & lưu trữ

| File | Nhiệm vụ |
| --- | --- |
| `lib/models/detection.dart` | Một phát hiện: `classId`, `className`, `confidence`, và `box` (tọa độ theo ảnh gốc). |
| `lib/models/history_entry.dart` | Một lượt quét đã lưu: bytes ảnh, kích thước, danh sách phát hiện, thời điểm lưu. |
| `lib/services/history_store.dart` | Danh sách các lượt đã lưu, dạng `ChangeNotifier`. Chỉ nằm trong bộ nhớ — mất khi tắt app. |

### Giao diện

| File | Màn hình / thành phần |
| --- | --- |
| `lib/screens/home_screen.dart` | **Chụp** — nền tối kiểu khung ngắm, khung nét đứt căn lá, chuyển chế độ Chụp lá / Thư viện, nút chụp lớn, nút HD đổi chất lượng ảnh, nút mở lịch sử. |
| `lib/screens/result_screen.dart` | **Kết quả** — ảnh kèm khung bao, tên bệnh và tên khoa học, hai thẻ Tin cậy / Mức độ, danh sách vùng phát hiện, nút LƯU và Xem cách xử lý. |
| `lib/screens/history_screen.dart` | **Lịch sử** — danh sách lượt đã lưu kèm ảnh thu nhỏ và chip mức độ; bộ lọc Tất cả / Có bệnh / Nặng / Tuần này. Bấm vào mở lại màn Kết quả. |
| `lib/screens/advice_screen.dart` | **Cách xử lý** — các bước đánh số theo từng loại bệnh, thẻ Lưu ý khuyến cáo hỏi trạm khuyến nông. |
| `lib/widgets/bounding_box_overlay.dart` | `CustomPainter` vẽ khung bao bo góc và nhãn phần trăm, tự co giãn theo kích thước ảnh đang hiển thị. |
| `lib/widgets/app_bottom_nav.dart` | Thanh điều hướng dưới (Quét / Lịch sử) dùng chung cho ba màn hình sau màn Chụp. |

### Tài nguyên & cấu hình Android

| Đường dẫn | Nội dung |
| --- | --- |
| `assets/models/best_fp32.tflite` | Model đã export, đóng gói vào APK. |
| `assets/models/labels.txt` | 6 tên lớp. |
| `assets/eval_images/` | 6 ảnh mẫu dùng cho bài test đánh giá on-device. |
| `pubspec.yaml` | Phụ thuộc: `tflite_flutter ^0.12.1`, `image_picker`, `image`. Khai báo assets. |
| `android/app/build.gradle.kts` | Đặt `noCompress += "tflite"` và Java 17. |
| `android/build.gradle.kts` | Ép mọi module con dùng JVM target 17 — cần thiết vì plugin `tflite_flutter` không tự ghim, gây lỗi build. |

---

## 5. Giao ước model

Ba thông số này phải khớp giữa lúc export và lúc chạy trong app; sai một chỗ là kết quả sai
lệch âm thầm.

| Hạng mục | Giá trị | Ghi chú |
| --- | --- | --- |
| Tensor vào | `[1, 3, 640, 640]` | float32, **NCHW** (kênh màu đứng trước), giá trị chuẩn hóa [0,1]. Đây là định dạng do pipeline export LiteRT-Torch mới sinh ra — khác NHWC mà đa số hướng dẫn TFLite cũ mô tả. |
| Tensor ra | `[1, 10, 8400]` | float32. 10 = 4 tọa độ khung (cx, cy, w, h — đã chuẩn hóa [0,1]) + 6 điểm số lớp. 8400 = số anchor. Không có NMS sẵn. |
| Ngưỡng | conf 0.25 · IoU 0.45 | Trùng mặc định của Ultralytics, nhờ vậy kết quả trên app so được trực tiếp với kết quả Python. |

Kiểm tra lại giao ước sau khi export model mới:

```bash
python - <<'EOF'
from ai_edge_litert.interpreter import Interpreter
interp = Interpreter(model_path="exports/best.tflite")
interp.allocate_tensors()
print(interp.get_input_details())
print(interp.get_output_details())
EOF
```

---

## 6. Build & chạy

**Yêu cầu:** Python có `ultralytics`, Flutter SDK, Android SDK, và một **JDK đầy đủ**
(không phải JRE).

### A · Huấn luyện lại từ đầu (tùy chọn)

```bash
cd /mnt/data/1_Projects/android_Computer-vision
pip install -r requirements.txt

# Huấn luyện (bỏ qua nếu dùng best.pt có sẵn)
python scripts/train.py --model yolov8n.pt --epochs 100 --batch 16 --imgsz 640

# Đánh giá trên tập test
python scripts/val.py \
  --weights runs/detect/runs/train/exp_groundnut_v1/weights/best.pt --split test
```

### B · Export model cho Android

```bash
# Bắt buộc dùng FP32 — bản lượng tử hóa không chạy được trên thiết bị
python scripts/export.py \
  --weights runs/detect/runs/train/exp_groundnut_v1/weights/best.pt \
  --format tflite --quantize none

# Kiểm tra nhanh bằng Python
python scripts/verify_tflite.py --model exports/best.tflite --source data/test/images

# Chuyển sang app
cp exports/best.tflite ../groundnut_disease_app/assets/models/best_fp32.tflite
cp exports/labels.txt  ../groundnut_disease_app/assets/models/labels.txt
```

### C · Build và cài app

```bash
cd /mnt/data/1_Projects/groundnut_disease_app
flutter pub get
flutter build apk --debug

# Khởi động máy ảo rồi cài
flutter emulators --launch Pixel_7a
adb install -r build/app/outputs/flutter-apk/app-debug.apk

# Hoặc chạy thẳng, có hot reload và log console
flutter run -d emulator-5554
```

> Lần build đầu tiên mất khoảng 10–15 phút vì Gradle phải tải NDK và toàn bộ phụ thuộc.
> Các lần sau khoảng 10–30 giây. Nếu chỉ sửa code Dart, dùng `flutter run` để hot reload
> thay vì build lại APK.

---

## 7. Kiểm thử

Ba tầng, kiểm tra ba thứ khác nhau:

| File | Kiểm tra điều gì |
| --- | --- |
| `test/nms_test.dart` | Thuật toán NMS: khử đúng khung trùng cùng lớp, giữ khung khác lớp, giữ khung không chồng lấn. |
| `test/yolo_postprocess_test.dart` | **Quan trọng nhất.** Nạp tensor thô có thật (`test/fixtures/raw_output.json`) và đối chiếu kết quả giải mã của Dart với kết quả Ultralytics trên cùng tensor đó. Đây là lưới an toàn cho phần code viết tay dễ sai nhất. |
| `test/widget_test.dart` | Smoke test: màn hình Chụp dựng được và hiện đủ hai nút chế độ. |
| `integration_test/batch_eval_test.dart` | Chạy 6 ảnh mẫu (mỗi lớp một ảnh) qua đúng pipeline thật trên máy ảo, in kết quả để so với Python. |

```bash
flutter test                                              # unit + widget
flutter test integration_test/batch_eval_test.dart -d emulator-5554
```

**Kết quả đối chiếu gần nhất:** trên cả 6 ảnh mẫu, app cho ra cùng số khung, cùng lớp và độ
tin cậy lệch không quá 1.5 điểm phần trăm so với Ultralytics — phần chênh đến từ khác biệt
thuật toán nội suy ảnh giữa hai nền tảng, không phải lỗi logic.

> `flutter test integration_test/…` tự **gỡ cài đặt app** sau khi chạy xong.
> Cài lại bằng `adb install -r` nếu cần dùng tiếp.

---

## 8. Bẫy đã gặp

Những lỗi đã mất thời gian truy vết. Ghi lại để lần sau không lặp lại.

### Model lượng tử hóa không chạy được trên Android

Bản export `--quantize w8a32` (3.2 MB) nạp và cấp phát tensor bình thường, nhưng đến bước
`interpreter.run()` thì báo `Bad state: failed precondition`. Nguyên nhân: pipeline export
LiteRT-Torch mới sinh ra toán tử mà runtime LiteRT 1.4.0 đi kèm `tflite_flutter` chưa hỗ trợ.
Cùng file đó chạy tốt trên Python vì Python dùng runtime mới hơn.

**Cách xử lý:** dùng `--quantize none` (FP32), đổi lại dung lượng 12 MB.

### Ép runtime LiteRT mới hơn làm hỏng nạp thư viện native

Ép Gradle dùng `litert:2.2.0` thì build qua nhưng chạy lỗi `libtensorflowlite_jni.so not found`
— bản mới đổi tên file `.so`, trong khi `tflite_flutter` ghim cứng tên cũ trong code FFI.
Hạ `tflite_flutter` về 0.11.0 (bundle TFLite tĩnh) cũng không xong: các thư viện TensorFlow
đời 2022 khai báo trùng namespace, bị AGP 9 chặn.

**Cách xử lý:** giữ nguyên `tflite_flutter ^0.12.1` mặc định.

### Máy chỉ có JRE, thiếu javac

Gradle báo `Toolchain installation does not provide the required capabilities: [JAVA_COMPILER]`.
Trên Fedora, gói `java-25-openjdk` không kèm trình biên dịch.

**Cách xử lý:** `sudo dnf install -y java-25-openjdk-devel`

### Gradle daemon nhớ trạng thái cũ sau khi cài JDK

Cài JDK xong build vẫn báo đúng lỗi cũ, vì daemon đang chạy đã cache kết quả dò toolchain
từ trước.

**Cách xử lý:** `cd android && ./gradlew --stop`

### Lệch JVM target giữa Java và Kotlin trong plugin

Lỗi `Inconsistent JVM-target compatibility`: module `tflite_flutter` không tự khai báo JVM
target nên Java nhắm 11 còn Kotlin nhắm theo JDK của máy. Đã xử lý bằng khối `subprojects`
trong `android/build.gradle.kts` ép mọi module về 17 — dùng `afterEvaluate` (loại trừ module
`app`) để ghi đè được cấu hình mà chính plugin đặt sau.

### Ultralytics 8.4.x đổi API export

Format `tflite` nay chuyển sang pipeline LiteRT, và **bỏ hẳn FP16**: cờ `--half` cũ báo lỗi
`quantize=16 (FP16) is not supported`. Kết quả export cũng là một file `.tflite` đơn lẻ chứ
không còn thư mục `best_saved_model/` như tài liệu cũ mô tả.

**Cách xử lý:** dùng `--quantize` thay cho `--half` / `--int8`.

---

## 9. Hạn chế hiện tại

Những chỗ cố ý làm đơn giản, cần biết trước khi mở rộng.

- **Chưa có camera preview trực tiếp.** Khung ngắm ở màn Chụp là hình tĩnh; bấm nút chụp sẽ mở
  app camera hệ thống qua `image_picker`. Muốn preview thật cần thêm package `camera` và xử lý
  luồng khung hình.
- **Mức độ bệnh là ước lượng thô.** Nhẹ / Trung bình / Nặng suy ra từ độ tin cậy của phát hiện,
  không phải đo diện tích tổn thương thực tế.
- **Lịch sử không lưu lâu dài.** `HistoryStore` chỉ giữ trong RAM, tắt app là mất. Cần thêm
  SQLite hoặc Hive nếu muốn lưu thật.
- **Tên bệnh vẫn hiển thị tiếng Anh** theo đúng nhãn model. Muốn hiện tiếng Việt cần thêm một
  bảng ánh xạ tên, không đổi nhãn gốc.
- **Model vẫn nhầm lẫn.** Ví dụ ảnh gán nhãn `brown Fungus Pod` bị đoán thành
  `Early and Late leaf spot` với độ tin cậy 88% — cả Python lẫn app đều cho cùng kết quả sai
  này, tức là hạn chế của model chứ không phải lỗi tích hợp.
- **Model FP32 nặng 12 MB** nên APK khá lớn. Chỉ giảm được khi runtime LiteRT phía Android hỗ
  trợ toán tử của bản lượng tử hóa.
