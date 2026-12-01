# Bệnh Đậu Phộng — nhận diện bệnh cây đậu phộng từ ảnh

[![CI](https://github.com/huynhthanhtien/groundnut_disease_app/actions/workflows/ci.yml/badge.svg)](https://github.com/huynhthanhtien/groundnut_disease_app/actions/workflows/ci.yml)
[![Release](https://github.com/huynhthanhtien/groundnut_disease_app/actions/workflows/release.yml/badge.svg)](https://github.com/huynhthanhtien/groundnut_disease_app/actions/workflows/release.yml)

Ứng dụng Flutter (Android) chụp/chọn ảnh lá hoặc quả đậu phộng, nhận diện bệnh bằng
mô hình YOLOv8 xuất sang TFLite (chạy hoàn toàn trên máy, không cần mạng), và
đưa ra hướng dẫn xử lý.

## Tải về và cài đặt

Bản phát hành mới nhất:
**<https://github.com/huynhthanhtien/groundnut_disease_app/releases/latest>**

1. Mở link trên bằng điện thoại Android.
2. Tải file `groundnut-disease-app-<phiên bản>-universal.apk` (cài được trên mọi
   máy). Máy 64-bit có thể dùng bản `arm64-v8a` nhẹ hơn, máy 32-bit cũ dùng bản
   `armeabi-v7a`.
3. Mở file vừa tải. Nếu Android hỏi, bật **"Cài đặt ứng dụng không rõ nguồn
   gốc"** cho trình duyệt hoặc ứng dụng quản lý file, rồi chọn **Cài đặt**.
4. Các bản sau cài đè lên bản cũ được (giữ nguyên lịch sử quét) vì mọi bản phát
   hành đều ký bằng cùng một khóa.

Yêu cầu: Android 7.0 (API 24) trở lên. File `SHA256SUMS.txt` trong mỗi bản phát
hành để kiểm tra file tải về.

## Tính năng

- **Quét bệnh AI:** chụp hoặc chọn ảnh, xem trước, kiểm tra độ sáng và độ rõ. Người dùng xác nhận đối tượng là cây đậu phộng trước khi phân tích. Kết quả đủ tin cậy có khung vùng nghi bệnh, độ tin cậy, triệu chứng, tác nhân và hướng xử lý. Ảnh không có phát hiện đủ tin cậy nhận kết quả **Không xác định**.
- **Cẩm nang ngoại tuyến:** bài viết có ảnh từ tài liệu cung cấp, tìm kiếm không dấu. Chủ đề gồm gieo trồng, 5 giai đoạn chăm sóc, phân bón, tưới tiết kiệm, IPM, thu hoạch và hỏi đáp. Tra cứu 8 nhóm bệnh, gồm lở cổ rễ/chết cây con và héo xanh vi khuẩn.
- **Nhật ký vườn:** nhiều hồ sơ thửa ruộng. Tự lưu ảnh và kết quả vào vườn đang theo dõi. Lượt quét cũ hoặc chưa chọn vườn có thể gán lại. Có ghi chép chăm sóc, tìm kiếm và so sánh hai ảnh.
- **Trợ lý cây đậu phộng:** trả lời ngoại tuyến bằng nội dung cẩm nang và ngữ cảnh vườn đang chọn. Hỏi bằng ảnh dùng luồng quét trên máy.
- **Tiện ích:** góc chăm sóc hôm nay, lịch mùa vụ, thư viện ảnh, thống kê và lịch nhắc trong app. Mục diễn đàn mở cổng Khuyến nông Quốc gia. Dự báo 3 ngày từ [Open-Meteo](https://open-meteo.com/en/docs) cần mạng và địa điểm do người dùng chọn.

## Cấu trúc

- `lib/data/` chứa nội dung bệnh và bài viết cẩm nang.
- `lib/services/` chứa nhận diện, kiểm tra ảnh, lưu vườn và lượt quét, tra cứu ngoại tuyến và dự báo.
- `assets/handbook/` chứa ảnh minh họa. Nguồn nằm trong từng bài hoặc hồ sơ bệnh.
- `assets/models/` chứa mô hình YOLOv8 TFLite và thứ tự nhãn.

Model được huấn luyện/xuất trong repo `android_Computer-vision`
(`scripts/export.py`). Thứ tự nhãn trong `labels.txt` phải khớp với model.

## Chạy

```bash
flutter pub get
flutter run            # cần thiết bị Android
flutter test           # unit + widget test
flutter test integration_test/batch_eval_test.dart   # chạy model thật trên thiết bị
flutter build apk --release            # APK universal (ký bằng release key nếu đã cấu hình)
flutter build apk --release --split-per-abi
```

## Phát hành tự động (CI/CD)

- `.github/workflows/ci.yml` — mỗi push vào `main` và mỗi pull request: chạy
  `flutter analyze` + `flutter test`.
- `.github/workflows/release.yml` — **mỗi push vào `main` tự động phát hành**:
  1. chạy `flutter analyze` + `flutter test`;
  2. tự tăng phiên bản (mặc định patch: `1.0.0` → `1.0.1`) và build number;
  3. commit `chore(release): v1.0.1+2` + tạo tag `v1.0.1`;
  4. build APK universal + APK theo ABI, kiểm tra chữ ký, tạo GitHub Release kèm
     hướng dẫn cài đặt và `SHA256SUMS.txt`.

Không cần làm gì thêm: sửa code → commit → push `main` → khoảng 5 phút sau bản
mới có trên trang Releases.

Điều khiển bằng commit message:

| Ghi trong commit message | Tác dụng |
| --- | --- |
| `[release:minor]` | tăng minor: `1.2.3` → `1.3.0` |
| `[release:major]` | tăng major: `1.2.3` → `2.0.0` |
| `[skip release]` | chỉ push code, không build/phát hành (vd. sửa README) |

Muốn nhảy thẳng tới một phiên bản cụ thể thì sửa `version` trong `pubspec.yaml`
lên cao hơn bản gần nhất (workflow tôn trọng version đó, chỉ đảm bảo build number
tăng). Sau khi workflow tự commit phiên bản mới vào `main`, ở máy nhớ
`git pull --rebase` trước khi push tiếp để tránh lệch nhánh.

Cần phát hành lại mà không tăng phiên bản: **Actions → Release → Run workflow**.
Vẫn có thể push tag thủ công (`git tag v1.2.3 && git push origin v1.2.3`) — tag
phải khớp `version` trong `pubspec.yaml`.

## Ký bản phát hành

APK trên GitHub Releases được ký bằng khóa phát hành riêng (không phải debug key),
nên cài được trên mọi máy và các bản cập nhật cài đè lên nhau được.

- Khóa ký: `android/app/release.jks`; mật khẩu/alias: `android/key.properties`.
  Cả hai đã nằm trong `.gitignore` — **đừng commit**, nhưng hãy **sao lưu ở nơi an
  toàn**. Mất khóa thì không thể phát hành bản cập nhật đè lên bản cũ được nữa
  (người dùng phải gỡ app rồi cài lại).
- CI lấy khóa từ 4 repo secrets: `ANDROID_KEYSTORE_BASE64`
  (nội dung `base64 -w0 android/app/release.jks`), `ANDROID_KEYSTORE_PASSWORD`,
  `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`. Đổi khóa thì cập nhật lại secrets.
- Máy chưa có `android/key.properties` vẫn build local được, nhưng bản đó ký bằng
  debug key — chỉ dùng để thử, không phát hành.

`android/key.properties` có dạng:

```properties
storePassword=<mật khẩu keystore>
keyPassword=<mật khẩu khóa>
keyAlias=groundnut
storeFile=release.jks
```

Sau này nếu đưa lên Google Play, dùng đúng khóa này (hoặc bật Play App Signing)
và build `flutter build appbundle --release`.

## Nội dung cần xác nhận

- Cán bộ BVTV cần duyệt nội dung bệnh và xác nhận sản phẩm đăng ký theo cây trồng, đối tượng và nhãn trước khi bật mục hoạt chất trong `lib/data/disease_info.dart`. Tham khảo [danh mục và văn bản sửa đổi của Cục Trồng trọt và Bảo vệ thực vật](https://ppd.gov.vn/he-thong-van-ban-318.html).
- Cần bản thống nhất của bảng Mini-pan. Bảng quy trình ghi mức tụt nước bằng mm, đoạn vận hành ghi cm, và tài liệu tập huấn trình bày theo vạch thước riêng. Lịch Hè Thu ghi tháng 3–4 trong quy trình và tháng 4–5 trong tài liệu tập huấn trên đất chuyển đổi.
- Mô hình hiện có 6 lớp bệnh. Muốn triển khai MobileNetV3, tự xác minh cây đậu phộng, nhận diện cây khỏe hoặc quét hai bệnh mới cần mô hình và dữ liệu ảnh gán nhãn tương ứng. Kiểm tra độ rõ dựa trên ảnh và mức lan từ khung phát hiện đều cần hiệu chỉnh thực địa.
- Trợ lý tra cứu cục bộ. Muốn bổ sung hội thoại sinh tự do cần dịch vụ AI và cách quản lý quyền truy cập. Nhật ký và lịch nhắc nằm trên máy. Cộng đồng đăng bài trong app và nhắc qua thông báo hệ thống là các phần riêng. Open-Meteo dùng gói [phi thương mại](https://open-meteo.com/en/terms).
