
# VN Dataset Log — Yến (Issue #11)

Nhật ký thu thập ảnh rác Việt Nam cho 5 lớp bao bì/đồ uống được giao cho Yến (`@Haiyen472k5`).

- **Nguồn lưu trữ:** Google Drive — thư mục `EcoSort` (link trong Issue #11), 5 thư mục lớp có tiền tố `Yen_`
- **Cấu trúc:** Option B — `Yen_<class>/yen_objXX/<ảnh>` (mỗi thư mục lá = 1 vật thể vật lý)
- **Thống kê ngày:** 2026-12-11 (đếm trực tiếp trên Drive)

## 1. Tổng hợp theo lớp

| # | Lớp (thư mục Drive)       | Mô tả                                                     | Vật thể có ảnh |      Số ảnh |  Ảnh/vật TB |   Đạt ngưỡng ≥ 8 vật   | Trạng thái huấn luyện           |
| - | ---------------------------- | ----------------------------------------------------------- | -----------------: | ------------: | ------------: | :--------------------------: | ----------------------------------- |
| 1 | `Yen_hop_sua_giay`         | Vỏ hộp sữa giấy (Vinamilk, TH true MILK, Fami, Milo...) |                 15 |            75 |           5.0 |              ✅              | Dùng train `ecosort_v2` (PR #20) |
| 2 | `Yen_coc_nhua_tra_sua`     | Cốc nhựa trà sữa, cà phê mang đi                     |                 10 |            50 |           5.0 |              ✅              | Dùng train `ecosort_v2` (PR #20) |
| 3 | `Yen_hop_xop_dung_thuc_an` | Hộp xốp đựng cơm/xôi (cả sạch lẫn dính đồ ăn)  |                  6 |            30 |           5.0 | ❌ (đạt mức ≥ 6 của v2) | Dùng train `ecosort_v2` (PR #20) |
| 4 | `Yen_vo_goi_mi_bim_bim`    | Vỏ gói mì tôm, túi bim bim                             |                 15 |            75 |           5.0 |              ✅              | Dùng train `ecosort_v2` (PR #20) |
| 5 | `Yen_tui_nilon_ban`        | Túi ni-lông đi chợ, túi đựng đồ ăn, màng bọc    |                 14 |            69 |           4.9 |              ✅              | Dùng train `ecosort_v2` (PR #20) |
|   | **Tổng**              |                                                             |       **60** | **299** | **5.0** |        **4/5**        | **5/5 lớp vào v2**          |

## 2. Chi tiết theo vật thể

| Lớp                         | Vật thể → số ảnh                                         |
| ---------------------------- | ------------------------------------------------------------- |
| `Yen_hop_sua_giay`         | obj01–obj15: 5 ảnh mỗi vật                                |
| `Yen_coc_nhua_tra_sua`     | obj02–obj11: 5 ảnh mỗi vật (obj01 trống)                 |
| `Yen_hop_xop_dung_thuc_an` | obj01–obj06: 5 ảnh mỗi vật                                |
| `Yen_vo_goi_mi_bim_bim`    | obj01–obj15: 5 ảnh mỗi vật                                |
| `Yen_tui_nilon_ban`        | obj01–obj02: 5 · obj03: 4 · obj04–obj14: 5 ảnh mỗi vật |

Các thư mục `yen_objXX` còn lại đã được tạo sẵn nhưng đang trống, nên không được tính: `Yen_coc_nhua_tra_sua/yen_obj01`, `yen_obj12–obj15`; `Yen_hop_xop_dung_thuc_an/yen_obj07–obj15`; `Yen_tui_nilon_ban/yen_obj15`.

## 3. Ghi chú kiểm duyệt chất lượng

- **Định dạng:** toàn bộ 299 ảnh là `.jpg`. **Không có file `.heic` hay `.png`.**
- **Quy trình chụp:** mỗi vật thể được chụp 5 ảnh với góc, ánh sáng hoặc nền khác nhau, theo quy trình Option B trong Issue #11.
- **Tuân thủ quy tắc 2 tầng:** không có thư mục `clean/` hay `dirty/`; mỗi thư mục lá chỉ chứa ảnh của một vật thể. Đồ sạch, đồ bẩn và đồ bị bóp méo nằm chung trong thư mục của lớp.
- **Nguồn ảnh:** chỉ có ảnh tự chụp tại Việt Nam, không copy ảnh từ HuggingFace/TrashNet.
- **Tên thư mục lớp:** trên Drive có tiền tố `Yen_` (ví dụ `Yen_hop_sua_giay`). Loader (`ml/src/data/bootstrap_dataset.py`) tự chuẩn hoá tên có tiền tố về `item_id` gốc, nên không cần đổi tên.
- **Độ lệch số ảnh/vật:** chỉ `Yen_tui_nilon_ban/yen_obj03` có 4 ảnh thay vì 5. Mức này chấp nhận được vì loader chia dữ liệu theo vật thể (Group-Split), nên không gây rò rỉ dữ liệu.
- **Thư mục trống:** loader sẽ bỏ qua các thư mục `yen_objXX` không có ảnh (liệt kê ở mục 2).

## 4. Kết luận

- Đã thu thập **299 ảnh / 60 vật thể**. **4/5 lớp** đạt ngưỡng ≥ 8 vật thể. `Yen_hop_xop_dung_thuc_an` có 6 vật, vẫn đủ ngưỡng ≥ 6 vật của `ecosort_v2`, nên **cả 5 lớp** đã được đưa vào huấn luyện `ecosort_v2.tflite` (PR #20).
