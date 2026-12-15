# EcoSort — User Flow v2 (bản chốt)

> **Dự án:** EcoSort, ứng dụng hỗ trợ phân loại rác tại nguồn cho hộ gia đình. INT2041_2, Nhóm 1.
> **Thay thế:** `USER_FLOW_AND_CLARIFICATION_DIALOG.md` (v1).
> **Căn cứ pháp lý:** CV 9368/BTNMT-KSONMT ngày 02/11/2023, *Hướng dẫn kỹ thuật về phân loại chất thải rắn sinh hoạt* (`luật.pdf`).
> **Prototype:** `ecosort_prototype_v2.html`. **Đánh giá:** `heuristic_walkthrough.md`.
> **Ngày chốt:** 14/11/2026 · **Đồng bộ với MVP (Issue #13):** 08/12/2026
> **Cập nhật v2.1 (15/12/2026, app v3.4):** nút **Danh mục** thay cho "Gõ tên" (mục 4.3), khung **Ngoài bỏ thùng** trên kết quả (mục 4.4), câu đọc nối thêm phần ngoài bỏ thùng (mục 4.5).

---

## 1. Ba nhóm rác theo CV 9368

| Nhóm | Tên chính thức | Tên ngắn trên UI | Màu ví dụ* |
|---|---|---|---|
| 1 | Chất thải rắn có khả năng tái sử dụng, tái chế | **Tái chế** | Cam `#C2410C` |
| 2 | Chất thải thực phẩm | **Thực phẩm** | Xanh `#2E7D32` |
| 3 | Chất thải rắn sinh hoạt khác | **Rác khác** | Xám `#4B5563` |
| 3.1 | Chất thải nguy hại (mục con trong Nhóm 3) | **Nguy hại** | Đỏ `#B42318` |

\* **CV 9368 không quy định màu thùng**; màu do địa phương quyết định. UI luôn ghi **tên nhóm trước, màu thùng sau**. Màu phải cấu hình được theo tỉnh/thành. Chữ trắng trên cả bốn màu đạt tương phản ≥ 4.5:1.

Mốc thời gian: Luật BVMT 2020 có hiệu lực từ 01/01/2022. CV 9368 yêu cầu các địa phương triển khai phân loại **chậm nhất 31/12/2024**.

---

## 2. Kiến trúc nhận diện hai tầng

| Tầng | Vai trò | Phạm vi |
|---|---|---|
| **Tầng 1: Mô hình ảnh** (`ecosort_v1.tflite`, on-device) | Nhận ra **loại đồ vật** (1 trong 20 lớp) và độ tự tin. **Không** phân biệt sạch/bẩn | **20 lớp** (`ml/labels.txt`) |
| **Tầng 2: State-Aware Knowledge Base** (`knowledge_base/rules.json`) | Quyết định **nhóm rác**, việc cần làm, lý do, mục CV 9368; hỏi trạng thái khi cần | **20 lớp**, trong đó **14/20** có `requires_clarification: true`, 5 lớp ra kết quả ngay, 1 lớp nguy hại (pin) |

**Ngưỡng tự tin duy nhất: `0.60`** (khớp `ClassifierResult.isConfident` trong `mobile/lib/features/classifier/classifier_model.dart`).
- `confidence >= 0.60` → tra Knowledge Base → (hỏi trạng thái nếu cần) → **ResultCard**.
- `confidence < 0.60` → **Low-Confidence Fallback**: Đèn pin · Chụp lại · Tìm kiếm offline.

| Loại lớp | Lớp (`item_id`) |
|---|---|
| Hỏi trạng thái (14) | `chai_nhua_pet`, `lon_nhom`, `hop_sua_giay`, `coc_nhua_tra_sua`, `giay_bao_sach_vo`, `thung_bia_carton`, `chai_lo_thuy_tinh`, `do_hop_kim_loai`, `la_chuoi_la_dong`, `hop_xop_dung_thuc_an`, `tui_nilon_ban`, `khau_trang_y_te`, `manh_gom_su_thuy_tinh_vo`, `vo_goi_mi_bim_bim` |
| Ra kết quả ngay (5) | `rau_cu_qua_thua`, `thuc_an_thua_com_canh`, `ba_tra_ca_phe`, `vo_trung`, `giay_an_da_qua_su_dung` |
| Nguy hại (1) | `pin_da_qua_su_dung` |

- Mỗi mục trong bảng tri thức là một **lớp** (gom các món có cùng cách xử lý), không phải món lẻ. Ví dụ: "Rau, củ, quả và vỏ quả", **không** dùng "Vỏ chuối". Tên món cụ thể nằm trong *từ khóa* để vẫn tìm được.
- Mỗi lớp được gắn **1 trong 10 loại vật liệu** để người dùng duyệt (mục 4.3).
- Luật thay đổi thì chỉ cần sửa JSON, không phải train lại mô hình.

---

## 3. Sơ đồ tổng thể

```mermaid
flowchart TD
    Open(["Mở EcoSort"]) --> Perm{"Có quyền camera?"}
    Perm -->|"Có"| Cam["Camera<br/>Nói · Chụp · Danh mục"]
    Perm -->|"Từ chối"| Search

    Cam -->|"Chụp"| Vision["Nhận diện ảnh on-device<br/>→ tên lớp + độ chắc chắn"]
    Cam -->|"Nói"| ASR["Giọng nói → văn bản"]
    Cam -->|"Danh mục"| Search

    subgraph SEARCH ["Tìm kiếm & duyệt"]
        Search["Ô tìm kiếm<br/>+ Hay được tra<br/>+ 10 loại vật liệu<br/>+ Xem tất cả 20 lớp"]
        Search -->|"Gõ"| Hits["Kết quả khớp<br/>(có dấu: khớp đúng dấu)"]
        Search -->|"Chọn loại vật liệu"| Cat["Danh sách lớp trong loại<br/>+ Gợi ý dễ nhầm"]
        Search -->|"Xem tất cả"| All["20 lớp, chia theo loại"]
        Hits -->|"Không có kết quả"| Cat
        Cat -->|"Không thấy"| Search
    end

    ASR --> KB["Tra bảng tri thức<br/>+ tách trạng thái trong câu nói"]
    Hits -->|"Chọn lớp"| KB
    Cat -->|"Chọn lớp"| KB
    All -->|"Chọn lớp"| KB

    Vision --> Hz{"Nguy hại?"}
    KB --> Hz
    Hz -->|"Có"| Hazard["Thẻ nguy hại (đỏ)<br/>Để riêng · cách bảo quản · điểm thu gom"]
    Hz -->|"Không"| Conf{"Độ chắc chắn"}

    Conf -->|"< 0.60"| Low["Low-Confidence Fallback<br/>Đèn pin · Chụp lại · Tìm kiếm offline"]
    Low -->|"Đèn pin / Chụp lại"| Cam
    Low -->|"Tìm kiếm offline"| Search

    Conf -->|"≥ 0.60"| Dep{"requires_clarification?<br/>(14/20 lớp)"}

    Dep -->|"Có"| QState["Hỏi trạng thái<br/>2 lựa chọn có hình + Không chắc"]
    Dep -->|"Không"| Result
    QState -->|"Chọn"| Result
    QState -->|"Không chắc / vuốt đóng"| Safe["Phương án an toàn<br/>+ ghi chú trên kết quả"]
    Safe --> Result

    Result["Kết quả<br/>Nhóm → Việc cần làm → Vì sao (kèm mục CV)<br/>hoặc: Tách làm N phần"]
    Result -->|"Đổi câu trả lời"| QState
    Result -->|"Sai rồi"| Report["Món này là gì?<br/>1 chạm chọn lớp đúng"]
    Report -->|"Không có trong danh sách"| Search
    Report --> Fixed["Kết quả đã sửa<br/>+ Cảm ơn, đã ghi nhận"]
    Result -->|"Quét món khác<br/>(tự ghi 1 lượt)"| Cam
    Fixed -->|"Quét món khác"| Cam
    Hazard -->|"Quét món khác"| Cam
```

---

## 4. Quy tắc

### 4.1 Ra quyết định (thứ tự ưu tiên)
1. **Nguy hại** (`is_hazardous`) → thẻ đỏ ngay, **không hỏi gì**.
2. **`confidence < 0.60`** → Low-Confidence Fallback (Đèn pin · Chụp lại · Tìm kiếm offline).
3. **`confidence >= 0.60` và `requires_clarification`** → hỏi trạng thái (`ClarificationDialog`).
4. Còn lại → ResultCard.

### 4.2 Câu hỏi làm rõ
- **Chỉ hỏi khi câu trả lời làm đổi nhóm.** Rửa, đổ nước, ép dẹt là *việc cần làm*, không phải câu hỏi.
- MVP hỏi **tối đa 1 câu** trạng thái cho mỗi lớp (`clarification_question_vi` trong `rules.json`).
- Mỗi câu có **2 lựa chọn kèm hình minh họa** và nút "Không chắc".
- **Không chắc / vuốt đóng** → chọn phương án an toàn hơn, và **ghi rõ trên kết quả** rằng app đã chọn thay.
- Nếu giọng nói đã chứa trạng thái (ví dụ "hộp giấy, còn sạch") → **không hỏi lại**.

### 4.3 Tìm kiếm & duyệt
- Mở màn tìm kiếm **không bao giờ trống**: Hay được tra, 10 loại vật liệu dạng lưới 2 cột (1 cột ở chế độ chữ to), nút "Xem tất cả" (20 lớp của Knowledge Base).
- Người dùng chọn theo **"món này làm bằng gì"**, không phải "nhóm mấy", vì người dùng không biết nhóm (đó chính là lý do họ mở app).
- Mỗi loại có một **gợi ý dễ nhầm** (khung vàng) để điều hướng sang loại đúng:

| Loại | Gợi ý |
|---|---|
| Đồ ăn, thức uống | Vỏ trái cây, rau củ là thực phẩm; vỏ trứng, vỏ ốc, vỏ hạt thì không. |
| Vỏ, bã, hạt | Trông giống thực phẩm nhưng là rác khác; vỏ chuối, vỏ cam ở mục "Đồ ăn". |
| Giấy, bìa | Giấy dính dầu mỡ, giấy ăn đã dùng không tái chế được. |
| Nhựa, hộp xốp | Hộp xốp và đồ nhựa dùng một lần là rác khác, dù đã rửa sạch. |
| Kim loại, thủy tinh | Sứ vỡ không đi cùng thủy tinh; nhiệt kế thủy ngân ở mục Hóa chất. |
| Pin, điện, bóng đèn | Pin và đèn tuýp là nguy hại; đồ điện tử giữ nguyên, không tháo. |
| Hóa chất, y tế | Hầu hết là nguy hại, phải để riêng. |
| Đồ vệ sinh đã dùng | Khẩu trang, bông băng của người bệnh thì để riêng như rác nguy hại. |
| Vải, gỗ, cao su | Còn dùng được thì nên cho, tặng. |
| Đồ to, cồng kềnh | Hẹn đơn vị thu gom; tháo rời ra thì phân loại từng phần. |

- Mỗi dòng kết quả hiện **nhóm ngay bên cạnh** (chấm màu + tên nhóm), hoặc "Hỏi thêm ›" nếu lớp đó cần câu hỏi.
- Gõ có dấu thì so khớp đúng dấu ("vỏ" không ra "vở", "vỡ"). Gõ không dấu thì so khớp cả từ khóa.
- Không có kết quả → hiện lưới loại vật liệu.

**Bản Flutter v3.4 (15/12/2026).** Nút "Gõ tên" ở thanh dưới đổi thành **Danh mục** (icon danh sách). Màn "Chưa nhận ra món này" đổi "Gõ tên món" thành **Tìm trong danh mục**. Lý do: nhãn cũ chỉ gợi ý gõ, trong khi người lớn tuổi thường muốn xem danh sách rồi chọn (nhận biết thay vì nhớ lại).
- Tiêu đề "Danh mục rác (20 loại)"; ô tìm kiếm gợi ý "Tìm tên rác, ví dụ: hộp sữa, kính vỡ". Mở sẵn **toàn bộ 20 lớp**, không tự bật bàn phím; bàn phím chỉ tự bật khi có chữ điền sẵn từ giọng nói.
- Hàng chip lọc **Tất cả · Tái chế · Thực phẩm · Rác khác · Nguy hại**. Một lớp có nhiều nhánh thì nằm trong mọi nhóm mà nhánh của nó có thể ra (ví dụ hộp sữa nằm cả ở Tái chế và Rác khác), nên lọc không làm mất món nào. Chip ẩn ở chế độ "Ý bạn là món nào?" sau giọng nói.
- Chọn một lớp vẫn đi luồng cũ: hỏi trạng thái nếu cần, rồi ra kết quả. Vì đây là **tra cứu, chưa quét**, kết quả mở từ bảng Danh mục (kể cả khi mở từ "Tìm trong danh mục", sau "Kết quả này sai?" hoặc danh sách "Ý bạn là món nào?") có nút chính **Quay lại màn hình chính** thay cho "Quét món khác", không có nút "Kết quả này sai?" / "Báo sai", và **không cộng điểm, không ghi lịch sử**.
- **Chưa làm trong Flutter:** Hay được tra, lưới 10 loại vật liệu và gợi ý dễ nhầm ở trên. Chip lọc theo **nhóm** lệch với nguyên tắc "chọn theo vật liệu, không theo nhóm" của mục này, xem mục 8.

### 4.4 Kết quả
- Thứ tự: **Nhóm** (chữ to nhất) → **Việc cần làm** (1–2 câu) → **Vì sao?** (thu gọn, có mục CV 9368).
- Nút chính: **Quét món khác** (tự ghi 1 lượt, không bắt tự khai "đã bỏ đúng").
- Nút phụ có nhãn chữ: **Nghe** · **Đổi câu trả lời** (nếu đã hỏi) · **Sai rồi**.
- Ghi chú khi: người dùng chọn "Không chắc", trạng thái lấy từ giọng nói, hoặc kết quả đã được sửa.
- **Ngoài bỏ thùng** (v3.4): khung nền xám nhạt nằm dưới hàng nút Nghe · Đổi câu trả lời, gồm 1 dòng gợi ý (`keep_tip_vi`, ≤ 70 ký tự) và nút **Xem cách làm / Ẩn bớt** để mở phần chi tiết (`keep_detail_vi`, ≤ 300 ký tự). Chỉ có ở 14 nhánh không nguy hại có cách tận dụng; nhánh nguy hại và nhánh bao bì còn bẩn (ví dụ hộp sữa còn dính sữa) không có khung này. Gợi ý không thay thế việc cần làm: hướng dẫn chính vẫn đúng theo CV 9368.

### 4.5 Giọng đọc (TTS)
- **Mặc định tắt** (persona văn phòng không muốn điện thoại phát tiếng).
- Tự bật khi người dùng bật "Chữ to, nút to", trừ khi họ đã tự chọn tắt. App nhớ lựa chọn này.
- Nút "Nghe" trên kết quả luôn đọc được, kể cả khi TTS đang tắt.
- **Nội dung câu đọc (v3.4):** chỉ một nút Nghe. Câu đọc = `tts_readout_vi` + " Ngoài bỏ thùng: " + `keep_tip_vi` (nếu nhánh có). **Không đọc** `keep_detail_vi` để câu đọc ngắn và việc cần làm luôn đứng trước. Ví dụ chai PET sạch: "Đây là chai nhựa sạch, hãy bóp dẹt và bỏ vào thùng rác tái chế. Ngoài bỏ thùng: Có thể gom bán ve chai hoặc cắt làm chậu cây."

---

## 5. Bảng kịch bản

| # | Kịch bản | Nhánh | Câu hỏi | Kết quả | Mục CV |
|---|---|---|---|---|---|
| 1 | Hộp giấy đựng đồ ăn | Hỏi trạng thái | "Hộp còn dính dầu mỡ hay thức ăn không?" | Còn dính → Rác khác · Còn sạch → Tái chế · Không chắc → Rác khác | 1.1.2 |
| 2 | Bóng đèn hỏng *(ngoài 20 lớp MVP, chỉ có trong prototype)* | Hỏi trạng thái | "Bóng đèn của bạn giống loại nào?" | Ống/xoắn → Nguy hại · LED → Tái chế · Không chắc → Nguy hại | 3.1.2, 1.8.1 |
| 3 | Ly trà sữa, cà phê mang đi | Tách phần | — | Đồ thừa → Thực phẩm · Màng + ống hút → Rác khác · Thân ly → Tái chế | 2.1, 3.3.3, 1.2.2 |
| 4 | Pin cũ | Nguy hại | — | Để riêng, giữ nguyên, mang tới điểm thu gom | 3.1.3 |
| 5 | Vỏ trứng, bã trà, bã cà phê | Dễ nhầm | — | Rác khác | 3.3.1 |
| 6 | Rau, củ, quả và vỏ quả | Ra ngay | — | Thực phẩm, đựng kín | 2 |
| 7 | Ảnh mờ, thiếu sáng | `< 0.60` | — | Low-Confidence Fallback: Đèn pin · Chụp lại · Tìm kiếm offline | — |
| 8 | Từ chối camera | Không có quyền | — | Mở thẳng màn tìm kiếm + banner hướng dẫn | — |
| 9 | Nói "hộp giấy, còn sạch" | Giọng nói có trạng thái | **Bỏ qua** | Tái chế | 1.1.2 |

---

## 6. Số thao tác (đường chính)

| Trường hợp | Số chạm | Đạt "2–3 thao tác"? |
|---|---|---|
| Vật rõ ràng | 1 (Chụp) | ✔ |
| Có câu hỏi | 2 (Chụp → Trả lời) | ✔ |
| Giọng nói có trạng thái | 1 (Nói) | ✔ |
| Tìm trong danh mục | 2–3 (Danh mục → gõ → chọn) | ✔ |
| Duyệt danh mục, không gõ | 2–3 (Danh mục → [chip nhóm] → Lớp) | ✔ |
| Báo sai | 2 (Sai rồi → Chọn lớp) | ✔ |

---

## 7. Mapping Figma

| Frame | Nội dung |
|---|---|
| `01_Camera` | Khung ngắm; 3 nút có nhãn: Nói · Chụp (80px) · Danh mục (v3.4, trước là Gõ tên); "Hôm nay đã phân loại N món"; nút Đọc to |
| `02_Ask_State` | Bottom sheet: tên món, câu hỏi (20px, đậm), gợi ý, 2 lựa chọn có hình 48px + chấm nhóm, link "Không chắc" |
| `03_Result` | Khối màu nhóm (Nhóm N / tên nhóm / tên lớp · thùng) → Việc cần làm → Vì sao? → Quét món khác → Nghe · Đổi câu trả lời · Sai rồi → khung Ngoài bỏ thùng (v3.4) |
| `03b_Result_Multi` | "Tách làm N phần", mỗi dòng có thanh màu nhóm |
| `03c_Hazard` | Khối đỏ, các bước đánh số, danh sách điểm thu gom |
| `04_Low_Confidence` | "Chưa nhìn rõ" (`< 0.60`): Đèn pin · Chụp lại · Tìm trong danh mục (v3.4, trước là Gõ tên) |
| `05_Search_Root` | Ô tìm kiếm, Hay được tra, lưới 10 loại, Xem tất cả |
| `05b_Search_Category` | Tên loại, khung gợi ý dễ nhầm (vàng), danh sách lớp kèm nhóm, "Không thấy? Chọn loại khác" |
| `05c_Search_All` | 20 lớp chia theo loại |
| `06_Report` | "Món này là gì?" danh sách lớp + "Món khác, để tôi gõ tên" |

**Design tokens:** nền `#F2EFE7`, bề mặt `#FBFAF6`, chữ `#1B1A17` (100/76/58% opacity); font Be Vietnam Pro 500/700; cỡ chữ 13/16/20/28 (chế độ chữ to 15/19/24/34); nút ≥ 52px (chữ to 64px); khoảng cách theo lưới 4/8.

---

## 8. Còn mở
- Túi nilon, vỏ snack màng ghép: chưa rõ mục (PDF bị cắt ở mục 1.2.1).
- Lá chuối, lá dong gói bánh: nằm giữa mục 2 và mục 3.3.1, cần Sở TN&MT xác nhận. Đây cũng là một task trong usability test.
- Khẩu trang thường hay của người bệnh: ứng viên cho câu hỏi làm rõ.
- Dữ liệu điểm thu gom chất thải nguy hại theo địa phương.
- Bảng màu thùng theo tỉnh/thành.
- **Danh mục lọc theo nhóm hay theo vật liệu** (v3.4): mục 4.3 chọn theo vật liệu vì người dùng không biết nhóm, còn bản Flutter v3.4 lọc theo nhóm. Cần chốt hướng và kiểm tra trong usability test tuần 13–15 (có người lớn tuổi).

---

## 9. Hướng phát triển (ngoài MVP)
- **Ngưỡng 3 mức** (bản thiết kế v2 ban đầu): `< 50%` chưa nhìn rõ + 2 phỏng đoán · `50–75%` hỏi loại/vật liệu khi lưỡng lự giữa 2 lớp khác nhóm · `≥ 75%` ra kết quả. Cần đánh giá lại khi có dữ liệu confidence thực tế từ `InferenceBenchmarkLogger`.
- **Mở rộng Knowledge Base lên ~45 lớp** phủ toàn bộ danh mục CV 9368 (bóng đèn, đồ điện tử, đồ cồng kềnh...), chỉ cần sửa JSON, không phải train lại mô hình cho các lớp chỉ tra bằng tìm kiếm.
- Tối đa 2 câu hỏi (vật liệu → trạng thái).

