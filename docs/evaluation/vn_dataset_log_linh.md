# VN Dataset Log — Linh (Issue #12)

Nhật ký thu thập ảnh rác Việt Nam cho 5 lớp bếp/sinh hoạt được giao cho Linh (`@NgocLinh2005`).

- **Nguồn lưu trữ:** Google Drive — thư mục `EcoSort` (link trong Issue #12)
- **Cấu trúc:** Option B — `<class>/linh_objXX/<ảnh>` (mỗi thư mục lá = 1 vật thể vật lý)
- **Thống kê ngày:** 2026-12-08 (đếm trực tiếp trên Drive)

## 1. Tổng hợp theo lớp

| # | Lớp (thư mục) | Mô tả | Vật thể có ảnh | Số ảnh | Ảnh/vật TB | Đạt ngưỡng ≥ 8 vật | Trạng thái huấn luyện |
|---|---|---|---:|---:|---:|:---:|---|
| 1 | `rau_cu_qua_thua` | Vỏ trái cây, cuống rau củ thừa | 10 | 50 | 5.0 | ✅ | Dùng train `ecosort_v2` (PR #20) |
| 2 | `thuc_an_thua_com_canh` | Cơm canh, thức ăn thừa | 9 | 44 | 4.9 | ✅ | Dùng train `ecosort_v2` (PR #20) |
| 3 | `giay_an_da_qua_su_dung` | Giấy ăn, khăn giấy đã dùng | 8 | 41 | 5.1 | ✅ | Dùng train `ecosort_v2` (PR #20) |
| 4 | `la_chuoi_la_dong` | Lá chuối, lá dong gói thực phẩm | 2 | 11 | 5.5 | ❌ | Giữ chế độ `HF+VN` |
| 5 | `ba_tra_ca_phe` | Bã trà, bã cà phê phin | 1 | 4 | 4.0 | ❌ | Giữ chế độ `HF+VN` |
| | **Tổng** | | **30** | **150** | **5.0** | **3/5** | |

## 2. Chi tiết theo vật thể

| Lớp | Vật thể → số ảnh |
|---|---|
| `rau_cu_qua_thua` | obj01–obj10: 5 ảnh mỗi vật |
| `thuc_an_thua_com_canh` | obj01: 4 · obj02: 5 · obj03: 4 · obj04: 5 · obj06: 5 · obj07: 6 · obj08: 5 · obj09: 5 · obj10: 5 (obj05 trống) |
| `giay_an_da_qua_su_dung` | obj01–obj07: 5 ảnh mỗi vật · obj08: 6 |
| `la_chuoi_la_dong` | obj01: 5 · obj02: 6 |
| `ba_tra_ca_phe` | obj01: 4 |

Các thư mục `linh_objXX` còn lại (tới `obj15`) đã được tạo sẵn nhưng đang trống, nên không được tính.

## 3. Ghi chú kiểm duyệt chất lượng

- **Định dạng:** toàn bộ là `.jpg`, riêng `la_chuoi_la_dong` có một số ảnh `.png`. **Không có file `.heic`.**
- **Tuân thủ quy tắc 2 tầng:** không có thư mục `clean/` hay `dirty/`; mỗi thư mục lá chỉ chứa ảnh của một vật thể.
- **Nguồn ảnh:** chỉ có ảnh tự chụp tại Việt Nam, không copy ảnh từ HuggingFace/TrashNet.
- **Độ lệch số ảnh/vật:** một số vật có 4 hoặc 6 ảnh thay vì đúng 5. Mức này chấp nhận được vì loader chia dữ liệu theo vật thể (Group-Split), nên không gây rò rỉ dữ liệu.
- **Thư mục trống:** `thuc_an_thua_com_canh/linh_obj05` và các thư mục dự phòng `obj11–obj15` không có ảnh. Loader sẽ bỏ qua các thư mục này.

## 4. Kết luận

- Đã thu thập **150 ảnh / 30 vật thể**. **3/5 lớp** đạt ngưỡng ≥ 8 vật thể và đã được đưa vào huấn luyện `ecosort_v2.tflite` (PR #20).
- Theo chỉ đạo của Lead (comment ngày 2026-12-07), **dừng chụp thêm** để dồn sức cho Issue #13 (docs/hci) và Issue #14 (Guerrilla Usability Test). Hai lớp `la_chuoi_la_dong` và `ba_tra_ca_phe` tiếp tục dùng dữ liệu `HF+VN`.

Closes #12
