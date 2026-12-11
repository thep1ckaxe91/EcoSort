# EcoSort — Heuristic Walkthrough (Prototype v2)

> **Phương pháp:** Heuristic Walkthrough (Sears, 1997): kết hợp *Cognitive Walkthrough* theo kịch bản và *Heuristic Evaluation* theo 10 nguyên lý của Nielsen (1994).
> **Đối tượng đánh giá:** `ecosort_prototype_v2.html` + `user_flow_v2.md`.
> **Người đánh giá:** Nhóm HCI (chuyên gia nội bộ). **Không có người dùng thật tham gia.**

> ⚠️ **Phân biệt rõ:** Đây là đánh giá **của chuyên gia, mô phỏng trên prototype**, *không phải* kiểm thử người dùng. Dữ liệu người dùng thật (thời gian task, SUS, Grad-CAM) được thu thập riêng trong **Guerrilla Usability Test (Issue #14)** → `docs/evaluation/usability_test_results.md`. Không trộn số liệu giữa hai tài liệu.

---

## 1. Giai đoạn 1 — Walkthrough theo 5 kịch bản

Với mỗi bước, người đánh giá trả lời 4 câu hỏi của Cognitive Walkthrough:
**Q1** Người dùng có muốn làm đúng việc này không? · **Q2** Họ có thấy được nút/hành động không? · **Q3** Họ có hiểu hành động đó dẫn tới mục tiêu không? · **Q4** Sau khi làm, họ có thấy phản hồi là đã tiến gần mục tiêu không?

| # | Kịch bản | Đường đi trên prototype | Q1 | Q2 | Q3 | Q4 | Vấn đề phát hiện |
|---|---|---|:-:|:-:|:-:|:-:|---|
| K1 | Hộp giấy đựng đồ ăn (hỏi trạng thái) | Chụp → `≥ 0.60` → Hỏi "Còn dính dầu mỡ?" → ResultCard | ✔ | ✔ | ✔ | ✔ | Câu hỏi rõ, 2 lựa chọn có hình và chấm màu nhóm. "Không chắc" chọn phương án an toàn (Rác khác) và có ghi chú trên kết quả. Không phát hiện lỗi. |
| K2 | Ly trà sữa (tách phần) | Chụp → `≥ 0.60` → "Tách làm 3 phần" | ✔ | ✔ | ? | ✔ | Màn "Tách làm 3 phần" dài, người lớn tuổi phải đọc 3 dòng. **Không khớp KB:** `coc_nhua_tra_sua` trong `rules.json` có `requires_clarification`, nhưng prototype tách phần mà không hỏi. |
| K3 | Pin cũ (nguy hại) | Chụp → thẻ đỏ, không hỏi | ✔ | ✔ | ✔ | ✔ | Thẻ đỏ hiện ngay, các bước đánh số rõ. Danh sách điểm thu gom là dữ liệu minh họa (đã ghi chú trên UI); app thật chưa có dữ liệu này. |
| K4 | Ảnh mờ, thiếu sáng | Chụp → `< 0.60` → Đèn pin / Chụp lại / Tìm kiếm offline | ✔ | ✔ | ✔ | ? | Màn vẫn hiện 2 phỏng đoán ngoài 3 nút; nếu cả 2 đoán sai, người dùng có thể chọn nhầm. Nút "Đèn pin" chỉ mô phỏng bằng toast rồi về camera, chưa thấy đèn bật thật. |
| K5 | Tìm kiếm không dấu "hop sua" | Gõ tên → gõ `hop sua` → chọn lớp → ResultCard | ✔ | ✔ | ✔ | ✔ | `hop sua` khớp từ khóa `hop sua giay` nhờ bỏ dấu (`norm()`). Gõ có dấu thì so khớp đúng dấu nên `hộp sữa` cũng ra. Không phát hiện lỗi. |

> ✔ = đạt · ? = có rủi ro · ✘ = không đạt.

---

## 2. Giai đoạn 2 — Đánh giá theo 10 nguyên lý Nielsen

Mức độ nghiêm trọng (Nielsen): **0** không phải lỗi · **1** thẩm mỹ · **2** nhỏ · **3** lớn · **4** thảm họa.

| # | Nguyên lý | Điểm tốt trong prototype | Vấn đề | Mức | Đề xuất |
|---|---|---|---|:-:|---|
| H1 | Hiển thị trạng thái hệ thống | Nhãn "Hôm nay đã phân loại N món"; toast xác nhận | Không có | 0 | — |
| H2 | Khớp với thế giới thực | Tên nhóm theo CV 9368; duyệt theo "món làm bằng gì" | Mục CV ("mục 1.1.2") trong "Vì sao?" là thuật ngữ hành chính, người dân ít hiểu | 1 | Giữ trong phần thu gọn, không đưa lên trên |
| H3 | Kiểm soát & tự do | "Đổi câu trả lời", "Sai rồi", vuốt đóng sheet | Bấm "Quét món khác" tự cộng 1 lượt, không có cách hoàn tác | 2 | Thêm "Hoàn tác" trong toast vài giây |
| H4 | Nhất quán & chuẩn | 4 màu nhóm dùng thống nhất; tên nhóm luôn đi trước màu | Ly trà sữa tách phần không hỏi, trong khi KB yêu cầu hỏi trạng thái | 2 | Đồng bộ prototype với `rules.json` |
| H5 | Phòng tránh lỗi | Ngưỡng `0.60` chặn kết quả sai; "Không chắc" → phương án an toàn | Không có | 0 | — |
| H6 | Nhận biết thay vì nhớ | Lựa chọn có hình minh họa; "Hay được tra" | Không có | 0 | — |
| H7 | Linh hoạt & hiệu quả | 3 đường vào: Chụp · Nói · Gõ tên; giọng nói có trạng thái bỏ qua câu hỏi | Chưa có lối tắt cho người dùng quen (ví dụ lịch sử món đã tra) | 1 | Cân nhắc sau MVP |
| H8 | Thẩm mỹ & tối giản | ResultCard: Nhóm → Việc cần làm → "Vì sao?" thu gọn | Màn tách 3 phần và màn nguy hại khá dài trên điện thoại nhỏ | 1 | Rút gọn câu, giữ "Vì sao?" thu gọn |
| H9 | Giúp nhận biết & khắc phục lỗi | Low-Confidence Fallback có 3 lối ra rõ ràng | Màn "Chưa nhìn rõ" vẫn có 2 phỏng đoán, dễ dẫn tới chọn nhầm | 2 | Đưa 3 nút Đèn pin · Chụp lại · Tìm kiếm lên trước, phỏng đoán xuống dưới |
| H10 | Trợ giúp & tài liệu | Gợi ý dễ nhầm (khung vàng); mục CV trong "Vì sao?" | Điểm thu gom nguy hại là dữ liệu giả | 2 | Ghi rõ trên app thật hoặc ẩn cho tới khi có dữ liệu địa phương |

---

## 3. Kiểm tra khả năng tiếp cận (WCAG 2.1 AA)

| Cặp màu | Tỷ lệ tương phản | Đạt AA (≥ 4.5:1) |
|---|---:|:-:|
| Chữ trắng / Tái chế `#C2410C` | 5.18:1 | ✔ |
| Chữ trắng / Thực phẩm `#2E7D32` | 5.13:1 | ✔ |
| Chữ trắng / Rác khác `#4B5563` | 7.56:1 | ✔ |
| Chữ trắng / Nguy hại `#B42318` | 6.57:1 | ✔ |
| Chữ phụ `--ink2` (76%) / nền `#F2EFE7` | 7.34:1 | ✔ |
| Chữ phụ `--ink3` **v2 cũ (58%)** / nền `#F2EFE7` | 4.12:1 | ✘ |
| Chữ phụ `--ink3` **đã sửa (66%)** / nền `#F2EFE7` | 5.27:1 | ✔ |

Thay đổi đã áp dụng vào `ecosort_prototype_v2.html` trong PR này: `--ink3` tăng từ `.58` → `.66` opacity.

Nút bấm ≥ 52px (chế độ chữ to 64px), vượt mức tối thiểu 44×44px của WCAG 2.5.5.

---

## 4. Tổng hợp vấn đề & ưu tiên sửa

| ID | Vấn đề | Nguyên lý | Mức | Trạng thái |
|---|---|---|:-:|---|
| P1 | Ngưỡng 3 mức (50/75%) không khớp app MVP | H4 | 3 | ✅ Đã sửa → ngưỡng duy nhất `0.60` |
| P2 | Màn "Chưa nhìn rõ" thiếu gợi ý bật đèn pin | H9 | 2 | ✅ Đã thêm nút "Đèn pin" |
| P3 | Chữ phụ `--ink3` chưa đạt tương phản AA | H8 / WCAG | 2 | ✅ Đã sửa |
| P4 | Ly trà sữa tách phần không hỏi, lệch `requires_clarification` trong KB | H4 | 2 | ⏳ Mở — đồng bộ ở bản prototype sau |
| P5 | "Quét món khác" tự cộng lượt, không hoàn tác | H3 | 2 | ⏳ Mở |
| P6 | Màn "Chưa nhìn rõ" vẫn ưu tiên 2 phỏng đoán | H9 | 2 | ⏳ Mở — sẽ kiểm chứng ở Issue #14 |
| P7 | Điểm thu gom nguy hại là dữ liệu minh họa | H10 | 2 | ⏳ Mở — ngoài phạm vi MVP |
| P8 | Mục CV trong "Vì sao?" khó hiểu với người dân | H2 | 1 | ⏳ Mở |

---

## 5. Hạn chế
- Người đánh giá là thành viên nhóm thiết kế nên có thể thiên vị (evaluator effect).
- Đánh giá trên prototype HTML, chưa phản ánh độ trễ nhận diện và điều kiện ánh sáng thật. Những yếu tố này được đo ở Issue #14 và Issue #22.
