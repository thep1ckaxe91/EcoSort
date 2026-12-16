# BÁO CÁO: ÁP DỤNG 8 NGUYÊN TẮC VÀNG (CHƯƠNG 7 – DESIGN RULES) VÀO THIẾT KẾ ỨNG DỤNG ECOSORT

**Môn học:** Tương tác Người – Máy (HCI), INT2041_2, Nhóm 1
**Người thực hiện:** Nguyễn Thị Hải Yến (23021756)
**Tài liệu gốc:** slide *Chương 7: Design Rules* (TS. Ngô Thị Duyên, Khoa CNTT, ĐHQGHN; theo Dix, Finlay, Abowd, Beale)
**Sản phẩm áp dụng:** EcoSort v3.4, ứng dụng Android hỗ trợ phân loại rác tại nguồn

---

## 1. Yêu cầu

1. Trình bày **bộ 8 nguyên tắc vàng** trong chương 7.
2. Chỉ ra **thiết kế được đưa ra dựa trên đâu**: 8 nguyên tắc xuất phát từ cơ sở lý thuyết nào, và thiết kế EcoSort dựa trên những căn cứ nào, nguyên tắc nào ứng với quyết định thiết kế nào.

Bảng tổng hợp 8 nguyên tắc và ánh xạ thiết kế sang EcoSort được tích hợp trực tiếp tại Mục 5 bên dưới và trong báo cáo tổng kết chính ([report.tex](report/report.tex)). Báo cáo này phân tích chi tiết.

---

## 2. Cơ sở lý thuyết (tóm tắt chương 7)

### 2.1. Ba loại luật thiết kế

| Loại | Đặc điểm | Ví dụ |
|---|---|---|
| **Principles** (nguyên lý) | Trừu tượng; tính khái quát cao, độ tin cậy thấp | Learnability, Flexibility, Robustness |
| **Standards** (tiêu chuẩn) | Do tổ chức quốc gia, quốc tế ban hành; độ tin cậy cao, phạm vi hẹp | ISO 9241: khả dụng = hiệu quả, hiệu suất, sự hài lòng |
| **Guidelines** (hướng dẫn) | Mang tính khuyên răn, khái quát; dùng được ở nhiều giai đoạn | **8 nguyên tắc vàng của Shneiderman**, 7 nguyên lý của Norman |

Ngoài ra còn **HCI patterns**: lời giải lặp lại được cho một vấn đề quen thuộc trong một bối cảnh cụ thể, ghi lại kinh nghiệm thiết kế thành công.

### 2.2. Ba nhóm nguyên lý hỗ trợ tính khả dụng

| Nhóm | Định nghĩa (slide) | Thành phần |
|---|---|---|
| **Learnability** (tính học được) | Mức độ dễ để người mới bắt đầu tương tác hiệu quả | Predictability, Synthesizability (honesty), Familiarity, Generalizability, Consistency |
| **Flexibility** (tính linh động) | Sự đa dạng trong cách người dùng và hệ thống trao đổi thông tin | Dialogue initiative, Multi-threading, Task migratability, Substitutivity, Customizability |
| **Robustness** (tính vững chắc) | Mức hỗ trợ người dùng đạt và đánh giá mục tiêu | Observability, Recoverability, Responsiveness, Task conformance |

### 2.3. Bộ 8 nguyên tắc vàng của Shneiderman

Slide xếp 8 nguyên tắc vào nhóm **Golden rules & heuristics**, là các luật thiết kế khái quát dùng làm **danh sách kiểm tra** cho thiết kế tốt:

1. **Strive for consistency** – Hướng tới tính nhất quán.
2. **Enable frequent users to use shortcuts** – Cho người dùng thường xuyên dùng lối tắt.
3. **Offer informative feedback** – Cung cấp phản hồi có thông tin.
4. **Design dialogs to yield closure** – Thiết kế hội thoại có điểm kết thúc.
5. **Offer error prevention and simple error handling** – Ngăn lỗi và xử lý lỗi đơn giản.
6. **Permit easy reversal of actions** – Cho phép quay lại hành động cũ.
7. **Support internal locus of control** – Hỗ trợ người dùng làm chủ.
8. **Reduce short-term memory load** – Giảm tải trí nhớ ngắn hạn.

### 2.4. 8 nguyên tắc vàng dựa trên đâu

8 nguyên tắc vàng là **guidelines**: chúng cụ thể hóa các **principles** ở mục 2.2 thành lời khuyên dễ áp dụng.

| # | Nguyên tắc vàng | Nguyên lý gốc |
|:-:|---|---|
| 1 | Nhất quán | Learnability: consistency, generalizability |
| 2 | Lối tắt | Flexibility: substitutivity, customizability |
| 3 | Phản hồi có thông tin | Robustness: observability, responsiveness; Learnability: synthesizability |
| 4 | Hội thoại có kết thúc | Learnability: predictability; Robustness: observability |
| 5 | Ngăn lỗi, xử lý lỗi đơn giản | Robustness: recoverability; Flexibility: task migratability |
| 6 | Đảo ngược hành động | Robustness: recoverability |
| 7 | Người dùng làm chủ | Flexibility: dialogue initiative |
| 8 | Giảm tải trí nhớ | Learnability: familiarity, predictability |

---

## 3. Giới thiệu ngắn về EcoSort

EcoSort giúp hộ gia đình phân loại rác theo **Luật BVMT 2020, Điều 75** và **CV 9368/BTNMT** thành 3 nhóm: Rác tái chế, Rác thực phẩm, Rác sinh hoạt khác (gồm chất thải nguy hại).

- **Cách nhập:** chụp ảnh (TFLite chạy trên máy, 20 lớp), nói tên món, hoặc chọn trong Danh mục.
- **Cách ra kết quả:** mô hình nhận ra loại đồ vật → tra `rules.json` → hỏi sạch/bẩn nếu cần → thẻ kết quả.
- **Người dùng mục tiêu:** Chị Lan (34 tuổi, nội trợ bận rộn) và Bác Tâm (62 tuổi, mắt kém, ngại gõ chữ).
- **Ràng buộc:** chạy offline, WCAG 2.1 AA, đọc kết quả bằng tiếng Việt.

---

## 4. Thiết kế EcoSort được đưa ra dựa trên đâu

| Căn cứ | Loại luật (theo slide) | Vai trò |
|---|---|---|
| **8 nguyên tắc vàng của Shneiderman** | Guidelines / golden rules | Danh sách kiểm tra chính cho luồng tương tác (mục 5) |
| **Nguyên lý khả dụng**, **7 nguyên lý của Norman**, Gestalt, định luật Fitts, mô hình tinh thần | Principles | Giải thích lý do của từng quyết định (bố cục, kích thước nút, thứ tự thông tin) |
| **ISO 9241**, **WCAG 2.1 AA** | Standards | Đặt con số cụ thể: tương phản ≥ 4.5:1, nút ≥ 48 dp, chữ lớn 2.0× không vỡ bố cục |
| **Persona và User Stories** (US-01 đến US-05) | Đầu vào | Xác định ai dùng, trong tình huống nào |
| **Luật BVMT 2020, CV 9368** | Ràng buộc nội dung | Quyết định nhóm rác, câu hỏi làm rõ, cảnh báo nguy hại |

Quy trình: nhóm thiết kế prototype v2, v3 → đánh giá chuyên gia bằng **Heuristic Walkthrough** → thử trên điện thoại thật (Honor X6) → sửa lại bản Flutter. Mỗi vòng đều dùng các căn cứ trên để đối chiếu.

---

## 5. Phân tích áp dụng từng nguyên tắc vào EcoSort

### 5.1. Nguyên tắc 1 – Hướng tới tính nhất quán

**Nội dung:** tình huống giống nhau thì thao tác, thuật ngữ, màu, bố cục giống nhau, để kiến thức người dùng học ở chỗ này dùng được ở chỗ khác.

**Thiết kế EcoSort:**
- Mỗi nhóm rác có **màu, tên và biểu tượng cố định** ở mọi màn: camera, chip lọc Danh mục, thẻ kết quả. Màu luôn đi kèm tên nhóm, không đứng một mình.
- Thẻ kết quả luôn theo thứ tự **Nhóm (chữ to nhất) → Việc cần làm → Vì sao?**, dù kết quả đến từ chụp, nói hay Danh mục.
- Thanh dưới luôn gồm **Nói · Chụp · Danh mục**, mỗi biểu tượng có nhãn chữ bên dưới.
- Hướng dẫn chỉ dùng tên nhóm (“Rác tái chế”), không dùng màu thùng, vì mỗi địa phương dùng màu thùng khác nhau.

**Hạn chế:** thử trên máy thật cho thấy nút Chụp, Nói, Danh mục vẫn sáng sau hộp thoại nhưng không bấm được; một số nhãn viết hoa không đều. Đã đề xuất làm tối nền mạnh hơn và chuẩn hóa nhãn.

### 5.2. Nguyên tắc 2 – Cho người dùng thường xuyên dùng lối tắt

**Nội dung:** người dùng quen cần ít bước hơn; hệ thống cho phép nhiều cách làm tương đương.

**Thiết kế EcoSort:**

| Trường hợp | Số chạm |
|---|:-:|
| Vật rõ ràng | 1 (Chụp) |
| Có câu hỏi trạng thái | 2 (Chụp → Trả lời) |
| Nói tên kèm trạng thái (“hộp giấy, còn sạch”) | 1 (Nói), app không hỏi lại |
| Tìm trong Danh mục | 2–3 |
| Báo sai | 2 |

- **Ba cách nhập tương đương** (chụp, nói, Danh mục) theo nguyên lý *substitutivity*: người bận tay dùng giọng nói, người không muốn bật camera dùng Danh mục.
- Danh mục cho **gõ không dấu** và **chip lọc theo nhóm** để rút gọn danh sách.
- Nút **Quét món khác** đưa thẳng về camera để quét liên tiếp.

**Hạn chế:** mục “Hay được tra” (lối tắt theo thói quen) mới có trong thiết kế, chưa có trong Flutter.

### 5.3. Nguyên tắc 3 – Cung cấp phản hồi có thông tin

**Nội dung:** mọi hành động đều có phản hồi; hành động càng quan trọng thì phản hồi càng nổi bật.

**Thiết kế EcoSort:**
- **Kết quả:** tên nhóm là chữ lớn nhất; việc cần làm đặt ngay dưới; căn cứ pháp lý gấp vào “Vì sao?”.
- **Chất thải nguy hại** (pin): thẻ đỏ, tiêu đề riêng “Chất thải nguy hại”, các bước đánh số.
- **Khi nói:** bảng “Đang nghe… nói tên món” hiện chữ nghe được theo thời gian thực, trình đọc màn hình đọc theo.
- **Khi không chắc** (độ tin cậy < 0,60): hiện “Chưa nhận ra món này” và 3 món có điểm cao nhất “Có phải là…?”, thay vì đoán bừa.
- **Âm thanh:** nút **Nghe** đọc kết quả bằng tiếng Việt.
- **Tiến độ:** dòng “Chuỗi N ngày · N điểm”.
- **Tốc độ phản hồi** (*responsiveness*): trên Honor X6, suy luận p95 = 616,4 ms; từ chụp tới thẻ kết quả p95 = 1.271 ms, đạt tiêu chí ≤ 8 giây (theo [báo cáo E2E](evaluation/android_e2e_qa_report.md)).

**Bài học:** bản cũ luôn báo “Chưa nhìn rõ… bật đèn Flash” mỗi khi độ tin cậy thấp, kể cả khi ảnh rõ nhưng món nằm ngoài 20 lớp. Đây là phản hồi **sai thông tin**, vi phạm nguyên lý *honesty*. Bản v3.4 đã sửa thành “Chưa nhận ra món này”.

### 5.4. Nguyên tắc 4 – Thiết kế hội thoại có điểm kết thúc

**Nội dung:** chuỗi thao tác có mở đầu, giữa, kết thúc; người dùng biết lúc nào việc đã xong.

**Thiết kế EcoSort:**
- Luồng chính: **Chụp → (Hỏi trạng thái) → Kết quả → Quét món khác**.
- Kết thúc rõ: bấm **Quét món khác** thì app ghi 1 lượt và cộng điểm, không bắt người dùng tự khai “đã bỏ đúng”.
- Phân biệt hai loại kết thúc: kết quả mở từ **Danh mục** là tra cứu, nên kết thúc bằng nút **Quay lại màn hình chính**, không cộng điểm, không ghi lịch sử. Người dùng không bị hiểu nhầm là đã quét.

### 5.5. Nguyên tắc 5 – Ngăn lỗi và xử lý lỗi đơn giản

**Nội dung:** thiết kế để khó mắc lỗi; khi có lỗi thì thông báo dễ hiểu, chỉ cách sửa.

**Thiết kế EcoSort – ngăn lỗi:**
- **Clarification Dialog:** 14/20 lớp (hộp sữa, hộp xốp, chai nhựa…) bắt buộc hỏi sạch/bẩn trước khi ra kết quả, vì trạng thái làm đổi nhóm rác. Chỉ hỏi khi câu trả lời làm đổi nhóm, tối đa 1 câu.
- **Ngưỡng tin cậy 0,60:** dưới ngưỡng thì không đưa kết quả.
- **Pin** đi thẳng tới cảnh báo nguy hại, không hỏi gì, tránh người dùng chọn nhầm.
- **Tìm kiếm có dấu so khớp đúng dấu** (“vỏ” không ra “vở”, “vỡ”).
- Nhánh nguy hại và bao bì bẩn **không có** gợi ý tái sử dụng, để người dùng không giữ lại chất thải cần bỏ riêng.

**Thiết kế EcoSort – xử lý lỗi:**
- Nhận nhầm → bấm **Báo sai**, app nói “Xin lỗi, app nhận nhầm. Bạn gõ tên món để tra nhé.” và mở Danh mục.
- Không nghe rõ → “Chưa nghe rõ. Bấm Nói và nói lại, hoặc chọn Danh mục.”
- Từ chối quyền camera → vẫn dùng được Danh mục.

Đây là *task migratability*: khi máy không chắc chắn, việc quyết định được chuyển lại cho người dùng.

### 5.6. Nguyên tắc 6 – Cho phép đảo ngược hành động

**Nội dung:** người dùng dễ dàng quay lại trạng thái trước, nên yên tâm thử.

**Thiết kế EcoSort:**
- **Đổi câu trả lời** ngay trên thẻ kết quả: chọn nhầm “Dính dầu mỡ” thì đổi lại, không phải chụp lại. Thay đổi cập nhật cùng lượt đó nên điểm không bị cộng hai lần.
- Hộp thoại xác nhận đóng được bằng **✕**, chạm vùng tối hoặc nút Back. Đóng chỉ quay về màn quét, không ghi lượt hay điểm, nên chạm nhầm không gây hậu quả.
- **Chụp lại** và **Báo sai** ngay trong hộp thoại.

**Bài học từ thử trên máy thật (11/12/2026):** chụp củ khoai, app nhận thành “Túi ni-lông đi chợ” và mở hộp thoại sạch/bẩn **không có nút thoát**. Người dùng buộc phải chọn một đáp án sai, và lỗi lan sang điểm. Đây là vi phạm cùng lúc nguyên tắc 5, 6, 7. Nhóm đã thêm nút Chụp lại, Báo sai và ✕ vào bản Flutter.

### 5.7. Nguyên tắc 7 – Hỗ trợ người dùng làm chủ

**Nội dung:** người dùng là người khởi xướng hành động, không bị hệ thống ép theo một đường.

**Thiết kế EcoSort:**
- Người dùng **tự chọn cách nhập**: Nói, Chụp hay Danh mục.
- **TTS mặc định tắt** (người dùng văn phòng không muốn điện thoại phát tiếng); chỉ tự bật khi người dùng bật chế độ **Chữ lớn**, và app nhớ lựa chọn của người dùng.
- App **không tự nhảy sang món thứ hai** khi nhận sai; người dùng chọn trong danh sách gợi ý.
- Mở Danh mục **không tự bật bàn phím**, để người dùng xem cả danh sách trước.
- Mỗi lượt nói chỉ mở **một** kết quả. Bản cũ xử lý cả chữ nghe tạm, khiến nói “pin tiểu” mở chồng hai màn.

### 5.8. Nguyên tắc 8 – Giảm tải trí nhớ ngắn hạn

**Nội dung:** hiển thị thông tin để người dùng nhận ra, thay vì phải nhớ lại (*recognition rather than recall*).

**Thiết kế EcoSort:**
- Đổi nút **“Gõ tên” thành “Danh mục”**: người lớn tuổi xem danh sách 20 lớp rồi chọn, không cần nhớ đúng tên món. Vẫn gõ được nếu muốn.
- Lựa chọn trạng thái có **hình minh họa** (hộp khô và hộp dính dầu) để so với vật đang cầm.
- **Tên món** luôn nằm trên kết quả; “Vì sao?” nhắc lại lựa chọn trước đó.
- **Một câu hỏi** mỗi lớp; câu đọc to có cấu trúc cố định: việc cần làm trước, gợi ý sau; không đọc phần chi tiết dài.
- Ba cách nhập đều có **nhãn chữ**, người mới không phải đoán chức năng biểu tượng.
- Câu hỏi dùng ngôn ngữ đời thường (“Hộp còn dính dầu mỡ hay thức ăn không?”), khớp nguyên lý *familiarity*.

**Hạn chế:** lưới 10 loại vật liệu kèm “gợi ý dễ nhầm” đã có trong thiết kế nhưng chưa có trong Flutter.

---

## 6. Đánh giá tổng hợp

| # | Nguyên tắc | Mức đáp ứng (bản Flutter v3.4) | Việc còn lại |
|:-:|---|---|---|
| 1 | Nhất quán | Đạt phần lớn | Làm tối nền sau hộp thoại; chuẩn hóa nhãn trong `rules.json` |
| 2 | Lối tắt | Đạt phần lớn | Thêm “Hay được tra” |
| 3 | Phản hồi có thông tin | Đạt | Kiểm tra TTS tiếng Việt và TalkBack trên máy thật |
| 4 | Hội thoại có kết thúc | Đạt | — |
| 5 | Ngăn lỗi, xử lý lỗi | Đạt phần lớn | Thêm nút “Không chắc” (phương án an toàn) vào hộp thoại Flutter |
| 6 | Đảo ngược hành động | Đạt | — |
| 7 | Người dùng làm chủ | Đạt | — |
| 8 | Giảm tải trí nhớ | Đạt phần lớn | Thêm lưới 10 loại vật liệu và gợi ý dễ nhầm |

Mức đáp ứng ở bảng trên là **đánh giá của chuyên gia** (nhóm tự đánh giá dựa trên mã và thử trên một máy), **chưa phải kết quả thử với người dùng**. Hiệu quả thật sẽ đo trong usability test tuần 13–15, có người lớn tuổi tham gia: tỷ lệ chọn đúng nhóm, thời gian hoàn thành, số lần chạm nhầm.

---

## 7. Kết luận

- **8 nguyên tắc vàng** của Shneiderman là **guidelines**, được cụ thể hóa từ ba nhóm nguyên lý **Learnability, Flexibility, Robustness**. Chúng là danh sách kiểm tra khái quát, chưa cho con số cụ thể.
- **Thiết kế EcoSort dựa trên** 8 nguyên tắc vàng làm khung kiểm tra chính, kết hợp với **nguyên lý** (Norman, Gestalt, Fitts, mô hình tinh thần) để giải thích quyết định, **tiêu chuẩn** (ISO 9241, WCAG 2.1 AA) để đặt con số, **persona** để xác định người dùng, và **Luật BVMT 2020, CV 9368** để quyết định nội dung.
- Nguyên tắc thể hiện rõ nhất là **ngăn lỗi (5)** qua Clarification Dialog và **giảm tải trí nhớ (8)** qua Danh mục. Thử trên máy thật cho thấy vi phạm nguyên tắc **5, 6, 7** cùng lúc (hộp thoại không lối thoát) gây hậu quả lớn nhất; lỗi này đã được sửa.

---

## Tài liệu tham khảo

1. Ngô Thị Duyên, *Chương 7: Design Rules*, bài giảng Tương tác Người – Máy, Khoa CNTT, ĐHQGHN (*7-Design Rules.ppt*).
2. A. Dix, J. Finlay, G. Abowd, R. Beale, *Human–Computer Interaction*, 3rd ed., Pearson, 2004.
3. B. Shneiderman et al., *Designing the User Interface: Strategies for Effective Human–Computer Interaction*, Pearson.
4. D. Norman, *The Design of Everyday Things*, Basic Books.
5. ISO 9241-11: Ergonomics of human–system interaction – Usability.
6. W3C, *Web Content Accessibility Guidelines (WCAG) 2.1*.
7. Luật Bảo vệ môi trường 2020, Điều 75; Công văn 9368/BTNMT-KSONMT (02/11/2023).
8. Tài liệu dự án: [user_stories_mvp.md](user_stories_mvp.md), [user_flow_v2.md](hci/user_flow_v2.md), [hci_review_v3.md](hci/hci_review_v3.md), [heuristic_walkthrough.md](hci/heuristic_walkthrough.md), [android_e2e_qa_report.md](evaluation/android_e2e_qa_report.md).
