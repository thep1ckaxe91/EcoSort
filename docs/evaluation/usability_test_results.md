# Báo cáo Kiểm thử Khả dụng Thực tế & Điểm SUS (Issue #14)

- **Người thực hiện & tổng hợp thực địa:** Ngô Thị Ngọc Linh (`23021608`)
- **Phiên bản kiểm thử:** EcoSort `v3.4` (Android Offline APK)
- **Thang đo sử dụng:** System Usability Scale (SUS — Brooke, 1996, 10 câu Likert 1–5) + 5 tác vụ thực nghiệm (Task 1–5)
- **Dữ liệu gốc:** [`sus_raw_scores.csv`](sus_raw_scores.csv) (xuất từ `EcoSort - SUS Responses.xlsx` trên Google Drive `_Final_Submission/SUS score/`)
- **Ảnh minh chứng thực địa:** [`usability_photos/`](usability_photos/) (`IMG_1055.JPG`–`IMG_1076.JPG` bản gốc trên Drive; ảnh chuẩn hóa EXIF phục vụ báo cáo trong `usability_photos/`)

---

## 1. Thành phần người tham gia (`n = 9`)

| Nhóm tuổi | Số lượng | Mã người tham gia | Tỷ lệ |
|---|---:|---|---:|
| `18-24` | 3 | `P01`, `P04`, `P07` | 33.3% |
| `25-54` | 3 | `P02`, `P05`, `P08` | 33.3% |
| `>=55` (người cao tuổi — đối chiếu Persona Bác Tâm) | 3 | `P03`, `P06`, `P09` | 33.3% |
| **Tổng cộng** | **9** | `P01`–`P09` | **100%** |

---

## 2. Bảng số liệu thô theo từng người tham gia

| Mã | Tuổi | Task 1: Quét vật thể (s) | Task 2: Tìm Danh mục (s) | Task 3: Tự bật Chữ lớn | Task 4: Chỉ đúng vùng đỏ Grad-CAM | Task 5: Tra cứu giọng nói | Điểm SUS | Nhận xét nguyên văn |
|---|---|---:|---:|---|---|---|---:|---|
| `P01` | `18-24` | 5.3 | 8.7 | Có (1) | Có (1) | Ngay lần đầu | **85.0** | — |
| `P02` | `25-54` | 7.2 | 11.2 | Có (1) | Không (0) | Ngay lần đầu | **77.5** | — |
| `P03` | `>=55` | 10.3 | 16.2 | Có (1) | Không (0) | Ngay lần đầu | **75.0** | *"chữ vẫn bé"* |
| `P04` | `18-24` | 4.2 | 9.4 | Có (1) | Có (1) | Ngay lần đầu | **77.5** | *"cần gợi ý vị trí chế độ người cao tuổi"* |
| `P05` | `25-54` | 7.9 | 13.1 | Không (0) | Có (1) | Sau khi nói lại | **72.5** | *"Cần gợi ý vị trí chữ to"* |
| `P06` | `>=55` | 7.6 | 11.8 | Có (1) | Có (1) | Ngay lần đầu | **87.5** | — |
| `P07` | `18-24` | 5.7 | 7.9 | Có (1) | Không (0) | Ngay lần đầu | **85.0** | — |
| `P08` | `25-54` | 6.8 | 10.6 | Có (1) | Có (1) | Ngay lần đầu | **82.5** | — |
| `P09` | `>=55` | 10.1 | 17.2 | Không (0) | Không (0) | Sau khi nói lại | **65.0** | *"Cần trợ giúp để bật nhận diện giọng nói"* |

---

## 3. Thống kê tổng hợp & Phân tích HCI

- **Điểm SUS trung bình toàn nhóm (`n = 9`):** **`78.61 / 100`** (độ lệch chuẩn `SD = 7.19`, nhỏ nhất `65.0`, lớn nhất `87.5`), vượt ngưỡng chuẩn tham chiếu `68.0` của thang đo SUS (Brooke, 1996).
  - Nhóm `18-24`: trung bình **`82.50`**
  - Nhóm `25-54`: trung bình **`77.50`**
  - Nhóm `>=55`: trung bình **`75.83`** (`P06` đạt `87.5`, `P03` đạt `75.0`, `P09` đạt `65.0`)
- **Task 1 (Quét vật thể qua camera):** Trung bình **`7.23 giây`** (nhỏ nhất `4.2 s`, lớn nhất `10.3 s`). `7/9` người hoàn thành dưới `8.0 s`; hai người cao tuổi (`P03`: `10.3 s`, `P09`: `10.1 s`) mất thêm thời gian căn vật thể vào khung ngắm.
- **Task 2 (Tìm kiếm trong Danh mục offline):** Trung bình **`11.79 giây`** (nhỏ nhất `7.9 s`, lớn nhất `17.2 s`).
- **Task 3 (Tự bật và dùng chế độ Người cao tuổi / Chữ lớn):** **`7/9` (77.8%)** tự thao tác thành công. Ba góp ý định tính (`P03`, `P04`, `P05`) chỉ rõ nút bật chế độ *Chữ lớn* trên góc trên bên phải cần có nhãn/gợi ý vị trí nổi bật hơn ở lần mở đầu tiên, và một số nhãn phụ vẫn cần tăng kích cỡ khi ở ngoài chế độ *Chữ lớn* (`P03`).
- **Task 4 (Giải thích ảnh Grad-CAM):** Chỉ **`5/9` (55.6%)** người dùng phổ thông chỉ đúng ý nghĩa vùng đỏ trên ảnh bản đồ nhiệt Grad-CAM. Kết quả thực nghiệm này xác nhận quyết định thiết kế của nhóm là hợp lý: giữ Grad-CAM làm công cụ kiểm định mô hình ngoại tuyến (`ml/reports/v3/gradcam_samples/`) thay vì hiển thị trực tiếp bản đồ nhiệt kỹ thuật lên màn hình chính vốn có thể gây nhiễu cho người cao tuổi.
- **Task 5 (Tra cứu bằng giọng nói tiếng Việt ASR):** **`9/9` (100%)** hoàn thành tác vụ (`7/9 = 77.8%` ngay lần nói đầu tiên; `2/9 = 22.2%` thành công ở lần nói lại; `P09 >= 55` cần hướng dẫn vị trí nút micro ban đầu).
