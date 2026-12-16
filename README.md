<h1 align="center">♻️ EcoSort</h1>
<p align="center">
  <a href="https://uet.vnu.edu.vn"><img src="https://img.shields.io/badge/VNU--UET-HCI%20Course%20Project-006241.svg" alt="VNU-UET HCI"></a>
  <img src="https://img.shields.io/badge/Branch%20Protection-main%20enforced-brightgreen.svg" alt="Branch Protection">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue.svg" alt="License: MIT"></a>
</p>
<p align="center">
  <strong>Ứng dụng Android hỗ trợ phân loại rác sinh hoạt</strong><br>
  Quét một món đồ bằng camera để biết món đó thuộc nhóm rác nào và cần xử lý ra sao trước khi bỏ.
</p>
<p align="center">
  <em>Đồ án môn Tương tác người – máy (HCI) của Nhóm 1, Trường Đại học Công nghệ, Đại học Quốc gia Hà Nội.</em>
</p>
<p align="center">
  <strong><a href="https://drive.google.com/drive/folders/1lpvE4CYeWSzwRugpjfK2tXYI_CEXMxNA">▶ Xem demo và tải APK</a></strong>
  &nbsp;·&nbsp; <a href="#cài-đặt-trên-android">Cài đặt trên Android</a>
  &nbsp;·&nbsp; <a href="#chạy-từ-mã-nguồn">Chạy từ mã nguồn</a>
</p>

## Bốn nhóm rác trong EcoSort

| Nhóm rác | Ví dụ thường gặp |
| --- | --- |
| ♻️ **Rác tái chế** | Giấy sạch, chai nhựa, lon kim loại, chai thủy tinh |
| 🍌 **Rác thực phẩm** | Cơm thừa, vỏ trái cây, rau củ bỏ đi |
| 🗑️ **Rác sinh hoạt khác** | Giấy ăn đã dùng, bao bì bẩn khó làm sạch |
| ⚠️ **Chất thải nguy hiểm** | Pin đã qua sử dụng, bóng đèn huỳnh quang thải bỏ |

EcoSort nhận dạng hình ảnh ngay trên điện thoại bằng TensorFlow Lite, kể cả khi ngoại tuyến. Ứng dụng xét cả tình trạng của món đồ khi đưa ra hướng dẫn. Chẳng hạn, với hộp nhựa còn dính thức ăn, EcoSort có thể nhắc người dùng làm sạch hộp trước khi bỏ vào thùng tái chế.

<p align="center">
  <img src="mobile/assets/illustrations/dirtybox.png" width="135" alt="Minh họa hộp còn dính thức ăn">
  &nbsp;→&nbsp;
  <img src="mobile/assets/illustrations/cleanbox.png" width="135" alt="Minh họa hộp sau khi làm sạch">
</p>

## Cài đặt trên Android

1. **Tải APK.** Trên điện thoại chạy Android 8.0 trở lên, mở liên kết Google Drive phía trên và tải bản APK phù hợp với thiết bị.
2. **Cài ứng dụng.** Mở tệp APK trong mục **Tải xuống**. Nếu Android yêu cầu, chọn **Cài đặt → Cho phép từ nguồn này** cho ứng dụng đang mở tệp. Quay lại tệp APK và nhấn **Cài đặt**.
3. **Quét thử.** Nhấn **Mở**, cấp quyền camera và hướng điện thoại vào món đồ cần phân loại. Khi dùng chức năng nhập bằng giọng nói, cấp quyền micrô nếu ứng dụng yêu cầu.

## Chạy từ mã nguồn

Cài Flutter SDK từ 3.38 trở lên với Dart từ 3.11 đến dưới 4.0, JDK 17 và bộ công cụ Android SDK. Bật **Gỡ lỗi USB** trên điện thoại Android, kết nối với máy tính và chấp nhận yêu cầu gỡ lỗi trên điện thoại.

Từ thư mục muốn lưu mã nguồn, chạy các lệnh sau. Nếu đã có mã nguồn, bắt đầu từ thư mục `mobile/` và chạy từ lệnh `flutter doctor`.

```bash
git clone https://github.com/thep1ckaxe91/EcoSort.git
cd EcoSort/mobile
flutter doctor
flutter pub get
flutter devices
flutter run
```

Nếu có nhiều thiết bị, dùng `flutter run -d <ID>` với ID điện thoại do `flutter devices` hiển thị. Mô hình và bộ quy tắc đã có trong mã nguồn. Để tự tạo APK, chạy `flutter build apk --release` trong thư mục `mobile/` và lấy tệp tại `build/app/outputs/flutter-apk/app-release.apk`.

## Cấu trúc kho mã nguồn

| Thư mục | Nội dung |
| --- | --- |
| [mobile/](mobile/) | Ứng dụng Flutter, giao diện camera, mô hình chạy trên điện thoại và dữ liệu đi kèm |
| [knowledge_base/](knowledge_base/) | Bộ quy tắc phân loại theo loại rác và tình trạng của vật phẩm |
| [ml/](ml/) | Mã huấn luyện, xử lý dữ liệu và xuất mô hình TensorFlow Lite |
| [docs/](docs/) | Tài liệu nghiên cứu người dùng, thiết kế tương tác và đánh giá khả dụng |
| [.github/](.github/) | Biểu mẫu báo lỗi, mô tả yêu cầu và đề nghị hợp nhất mã |

## Thành viên Nhóm 1

| Thành viên | Mã sinh viên | Vai trò và nhiệm vụ | Đóng góp |
| --- | --- | --- | ---: |
| Đào Phương Nam | 23021639 | Trưởng nhóm, phụ trách phần xử lý dữ liệu và tương tác đa phương thức. Xây dựng bộ quy tắc phân loại, tích hợp nhận dạng và tổng hợp giọng nói, quản lý kho mã nguồn và kiểm tra tích hợp liên tục. | 33% |
| Nguyễn Thị Hải Yến | 23021756 | Quản lý dự án và phát triển ứng dụng. Điều phối các đợt phát triển, thiết kế kiến trúc Flutter, xây dựng chức năng xem trước hình ảnh camera và tích hợp mô hình TFLite trên thiết bị. | 33% |
| Bùi Khánh An | 23021459 | Phụ trách học máy. Chuẩn bị dữ liệu, chia tập theo nhóm để tránh rò rỉ dữ liệu, tinh chỉnh MobileNetV3/EfficientNet, lượng tử hóa INT8 sau huấn luyện và xuất mô hình TFLite. | 1% |
| Ngô Thị Ngọc Linh | 23021608 | Phụ trách thiết kế trải nghiệm và kiểm thử. Nghiên cứu người dùng, xây dựng chân dung người dùng và nguyên mẫu Figma, đánh giá khả dụng bằng thang SUS và phương pháp nói thành lời khi thao tác, kiểm thử chức năng. | 33% |

<details>
<summary><strong>Quy trình đóng góp</strong></summary>

Tạo nhánh riêng theo mục đích thay đổi, chẳng hạn `feat/mobile-camera-preview` cho tính năng, `fix/kb-schema-validation` cho bản sửa lỗi hoặc `docs/sprint-1-personas` cho tài liệu. Gửi pull request để nhóm rà soát trước khi hợp nhất vào `main`. Khi bổ sung commit sau khi được duyệt, cần được duyệt lại.

Giữ lại chú thích và tài liệu trong mã của các thành viên. Lưu ảnh và tệp nén của bộ dữ liệu huấn luyện bên ngoài Git. Khi sửa ứng dụng, chạy `flutter analyze` và `flutter test` trong thư mục `mobile/` trước khi gửi pull request.

</details>
