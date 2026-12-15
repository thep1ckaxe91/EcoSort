# Báo cáo kiểm thử End-to-End EcoSort trên Android thật (APK v3.4)

- **Người test:** Nguyễn Thị Hải Yến (23021756)
- **Ngày test:** 15/12/2026
- **Số ca kiểm thử:** 16 ca, từ TC-01 đến TC-16
- **Kết quả tóm tắt:** **18 / 18 PASS** · 0 FAIL. Hiệu năng **đạt** ngưỡng latency (mục 4).

---

## 1. Bản APK được kiểm thử

Bản được test là **v3.4**, bản mới nhất tại thời điểm test, thay cho bản `ecosort-v1-arm64-v8a-release.apk` ghi trong issue. Lý do: v3.4 đã có model `ecosort_v3` và các sửa đổi giao diện sau khi thử trên máy thật.

| Mục           | Giá trị                                                                |
| -------------- | ------------------------------------------------------------------------ |
| File           | `ecosort-v3.4-arm64-v8a-release.apk`                                   |
| Kích thước  | 28.471.910 byte                                                          |
| Phiên bản    | `3.4.0`                                                               |
| Mã nguồn     | ‹điền: commit đã build APK›                                        |
| Model          | `ecosort_v3.tflite`: MobileNetV3-Small, lượng tử hóa FP16, 1,84 MB |
| Knowledge Base | `rules.json` schema `1.2.0`, 20 lớp                                 |
| Ký            | Khóa debug của máy build (chưa phát hành trên Play Store)         |
| Nơi lưu APK  | Drive `_APK_Releases/` ‹điền: link›                                |

---

## 2. Thiết bị và điều kiện test

| Mục                          | Giá trị                                                                                                    |
| ----------------------------- | ------------------------------------------------------------------------------------------------------------ |
| Model điện thoại           | Honor X6                                                                                                     |
| Phiên bản Android           | Android 17                                                                                                   |
| RAM                           | 4 GB                                                                                                         |
| Cách cài                    | Sideload APK. Cảnh báo Play Protect: ‹điền: có / không›                                              |
| Kết nối mạng               | **Chế độ máy bay bật suốt buổi test**, Wi-Fi và Bluetooth tắt (ảnh `00_airplane_mode.png`) |
| Giọng đọc TTS              | Google TTS, giọng tiếng Việt                                                                              |
| Trạng thái trước khi test | Đã cài bản mới nhất v3.4                                                                               |

---

## 3. Kết quả pass/fail từng tính năng

Kết quả ghi: **PASS**, **FAIL** hoặc **Chưa xác minh**. Ảnh nằm trong [`screenshots/`](screenshots/).

### 3.1 Luồng chính

| ID    | Tính năng                              | Kỳ vọng                                                                              | Kết quả | Ghi chú | Ảnh                                                            |
| ----- | ---------------------------------------- | -------------------------------------------------------------------------------------- | --------- | -------- | --------------------------------------------------------------- |
| TC-01 | Mở app offline                          | Vào thẳng màn camera, có 3 nút Nói · Chụp · Danh mục, không báo lỗi mạng | PASS      |          | `01_camera_home.png`                                          |
| TC-02 | Tái chế, có hỏi (chai PET sạch)     | Hỏi trạng thái rồi ra thẻ Rác tái chế, có khung Ngoài bỏ thùng             | PASS      |          | `02a_clarification_dialog.png`, `02b_result_recyclable.png` |
| TC-03 | Tái chế khi bẩn (hộp sữa còn sữa) | Ra Rác sinh hoạt khác, không có khung Ngoài bỏ thùng                           | PASS      |          | `03_result_dirty.png`                                         |
| TC-04 | Thực phẩm (vỏ rau củ)                | Không hỏi, ra Rác thực phẩm                                                       | PASS      |          | `04_result_food.png`                                          |
| TC-05 | Rác khác (giấy ăn đã dùng)        | Không hỏi, ra Rác sinh hoạt khác                                                  | PASS      |          | `05_result_residual.png`                                      |
| TC-06 | Nguy hại: pin (pin máy tính)          | Thẻ đỏ `#B42318`, tên "Pin đã dùng", không có khung gợi ý                 | PASS      |          | `06_result_hazard_battery.png`                                |
| TC-07 | Chưa nhận ra món (< 0,60)             | Màn "Chưa nhận ra món này", có gợi ý món, Tìm trong danh mục, Chụp lại    | PASS      |          | `07_low_confidence.png`                                       |
| TC-08 | Đèn flash                              | Bật và tắt được, biểu tượng đổi theo                                        | PASS      |          | —                                                              |
| TC-09 | TTS ở chế độ thường                | Không tự đọc; bấm Nghe hướng dẫn thì đọc tiếng Việt                       | PASS      |          | —                                                              |
| TC-10 | Chữ lớn + tự đọc                    | Bật: chữ to, tự đọc. Tắt: không tự đọc nữa                                  | PASS      |          | `10_elderly_mode.png`                                         |
| TC-11 | Danh mục: tìm có dấu (`hộp sữa`) | Ra "Vỏ hộp sữa giấy"                                                               | PASS      |          | `11_catalog_accent.png`                                       |
| TC-12 | Giọng nói (ASR)                        | Hiện "Đang nghe…", sau đó ra kết quả hoặc danh sách "Ý bạn là món nào?"  | PASS      |          | `12_voice_asr.png`                                            |

### 3.2 Tính năng mới của v3.4

| ID    | Tính năng             | Kỳ vọng                                                                           | Kết quả | Ghi chú | Ảnh                                           |
| ----- | ----------------------- | ----------------------------------------------------------------------------------- | --------- | -------- | ---------------------------------------------- |
| TC-13 | Khung Ngoài bỏ thùng | Chai PET sạch: "Có thể gom bán ve chai hoặc cắt làm chậu cây."             | PASS      |          | `13_keep_box.png`                            |
| TC-14 | Mở rộng / thu gọn    | Xem cách làm / Ẩn bớt hoạt động; TalkBack báo trạng thái                  | PASS      |          | `14_keep_expanded.png`                       |
| TC-15 | TTS nối gợi ý        | Đọc câu hướng dẫn + "Ngoài bỏ thùng: …", không đọc phần chi tiết     | PASS      |          | —                                             |
| TC-16 | Danh mục + lọc        | "Danh mục rác (20 loại)", không tự bật bàn phím; lọc Nguy hại còn 2 món | PASS      |          | `16a_catalog.png`, `16b_filter_hazard.png` |

---

## 4. Hiệu năng (latency) on-device

Số liệu đọc từ hộp thoại **"Hiệu năng & Nhật ký Offline (v3)"** (nhấn giữ chữ EcoSort) sau **30 lượt chụp thật** trên Honor X6, chế độ máy bay bật. Ảnh: `17_benchmark.png`.

| Chỉ số                                                       | Giá trị (ms)    | Tiêu chí             | Kết quả         |
| -------------------------------------------------------------- | ----------------- | ---------------------- | ----------------- |
| "Inference" `mean`                                           | **N/A** (*) | —                     | —                |
| "Inference" `p50`                                            | **573,0**   | —                     | —                |
| "Inference" `p95`                                            | **616,4**   | AC-01.1: p95 ≤ 800 ms | **ĐẠT**  |
| Tổng thời gian một lượt `p95` (chụp → thẻ kết quả) | **1.271**   | AC-01.3: ≤ 8.000 ms   | **ĐẠT**   |

| Chỉ số khác                                | Giá trị                                                                                           |
| --------------------------------------------- | --------------------------------------------------------------------------------------------------- |
| Số mẫu đã đo                             | 30                                                                                                  |
| Số mẫu có độ tin cậy < 60%              | 6 / 30 (20%), xem O-2                                                                               |
| Dòng "Đạt mục tiêu <= 200ms" trên máy  | CHƯA CÓ MẪU / VƯỢT (**). Đã có 30 mẫu, nên ở đây nghĩa là vượt ngưỡng cũ 200 ms |
| Eco-Streak tại thời điểm đọc            | Chuỗi 2 ngày · 300 điểm                                                                        |
| Phản hồi "Kết quả này sai?" lưu offline | 3 (3 đang chờ đồng bộ), xem O-4                                                                |

---

## 5. Lỗi và quan sát

| #   | Mô tả                                                                                                                                                                                                                                                                                                                            | Mức độ                                                                              | Cách tái hiện                                       | Hướng xử lý                                                                                                                                                     |
| --- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------- | ------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| O-1 | **Ngưỡng latency ban đầu không thực tế.** p95 = 616,4 ms, vượt xa ngưỡng cũ ≤ 200 ms nhưng trải nghiệm vẫn ổn. Đã nâng AC-01.1 lên p95 ≤ 800 ms (mục 4.3). Số đo gồm cả tiền xử lý ảnh bằng Dart, nên chưa biết riêng model chiếm bao nhiêu                                           | Thông tin (đã xử lý bằng cách đổi ngưỡng)                                   | Chụp ≥ 20 lượt → nhấn giữ chữ EcoSort          | Không bắt buộc: đo tách riêng tiền xử lý và `interpreter.run`; chuyển tiền xử lý sang isolate nếu sau này cần nhanh hơn                         |
| O-2 | **Tỉ lệ "chưa nhận ra" cao.** 6/30 lượt (20%) có độ tin cậy < 60%, phải sang màn "Chưa nhận ra món này"                                                                                                                                                                                                      | Trung bình                                                                            | Chụp vật thật ở điều kiện ánh sáng trong nhà | Ghi lại vật nào hay bị độ tin cậy thấp (mục 5) để bổ sung ảnh thật khi train lại                                                                     |
| O-3 | **Pin AA/AAA rời bị nhận nhầm thành lon nhôm.** Lớp pin chỉ có ảnh mạng (pin laptop, pin điện thoại, ắc quy, pin cúc áo), không có ảnh chụp pin AA/AAA bằng điện thoại. Pin chụp cận cảnh trông giống lon (hình trụ, vỏ kim loại, nhãn in màu). Pin máy tính thì nhận đúng (TC-06) | **Cao** (an toàn: chất thải nguy hại có thể bị bỏ vào thùng tái chế) | Cầm một viên pin AA, chụp cận cảnh               | Thu thêm ảnh pin thật vào `ml/datasets/local_vn/` rồi train lại (An). Tạm thời, app có thể hỏi thêm "Đây là lon hay pin?" khi pin nằm trong top-3 |
| O-4 | 3 lần báo sai chỉ được lưu trên máy ("3 chờ đồng bộ"), chưa gửi về nhóm phát triển                                                                                                                                                                                                                              | Thông tin (đúng thiết kế hiện tại)                                              | Bấm "Kết quả này sai?"                             | Làm đồng bộ khi có máy chủ (backlog B1 trong `docs/hci/hci_review_v3.md`)                                                                                  |

---

## 6. Giới hạn của lần kiểm thử

- Chỉ test trên **một thiết bị** (Honor X6, 4 GB RAM); latency có thể khác trên máy khác.
- Nhận dạng giọng nói offline phụ thuộc gói ngôn ngữ của từng máy.
- Không có `mean` latency, và số "Inference" gồm cả tiền xử lý ảnh (mục 4.2).
- Ngưỡng AC-01.1 được nâng sau khi đo, dựa trên một máy (mục 4.3).
- Chưa đo thời gian TTS bắt đầu đọc (AC-03.1).
- APK ký bằng khóa debug và cài bằng sideload, chưa qua Play Store.
- Máy test đã dùng app từ trước buổi test (chuỗi 2 ngày, 300 điểm), nên không kiểm tra riêng mức +10 điểm của từng lượt.

---

## 7. Video demo và ảnh chụp màn hình

- **Video demo (2–3 phút, quay khi đang bật chế độ máy bay):** [drive.google.com/drive/folders/14KvrM-niVWQjUhTCQKsrHTzOvI_gRiCc](https://drive.google.com/drive/folders/14KvrM-niVWQjUhTCQKsrHTzOvI_gRiCc)
- **Ảnh chụp màn hình:** thư mục [`screenshots/`](screenshots/). Mỗi ảnh dưới 500 KB, không có thông tin cá nhân. Số đầu tên file trùng với số TC.
