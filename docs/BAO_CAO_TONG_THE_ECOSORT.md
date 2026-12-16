# BÁO CÁO TỔNG THỂ HỆ THỐNG ECOSORT

> **GHI CHÚ BIÊN TẬP (xóa toàn bộ khối này khi hoàn thiện báo cáo)**
> - Mỗi chỗ cần chèn ảnh có dòng **[CHÈN HÌNH] Hình N: …** và ngay dưới là khối **Ghi chú chèn ảnh** cho biết file ảnh nằm ở đâu trong repo. Sau khi chèn ảnh, xóa dòng [CHÈN HÌNH] và khối ghi chú; giữ lại chú thích “Hình N: …” dưới ảnh.
> - Không dùng 7 ảnh trong Report.docx cũ: đó là ảnh của mô hình phiên bản 2 và sơ đồ luồng cũ.
> - **Lưu ý về ảnh chụp màn hình:** hầu hết ảnh trong `docs/evaluation/screenshots/` có biểu tượng Wi-Fi và sóng di động trên thanh trạng thái. Trong khi đó báo cáo (mục 5.2) ghi “chế độ máy bay được bật suốt buổi kiểm thử”. Nên chụp lại khi bật chế độ máy bay, hoặc sửa câu ở mục 5.2 cho khớp với ảnh.
> - Trích dẫn dạng [n] ứng với tài liệu số n trong mục Tài liệu tham khảo.

**Ứng dụng di động hỗ trợ phân loại rác tại nguồn theo Luật Bảo vệ môi trường 2020**

- **Môn học:** Tương tác Người – Máy (INT2041_2), Trường Đại học Công nghệ, ĐHQGHN
- **Nhóm thực hiện:** Nhóm 1
- **Thời điểm:** tháng 12/2026 (ứng dụng phiên bản 3.4, mô hình nhận diện phiên bản 3)

| Thành viên | MSSV | Vai trò |
|---|---|---|
| Đào Phương Nam | 23021639 | Trưởng nhóm; xây dựng cơ sở tri thức và tương tác đa phương thức |
| Ngô Thị Ngọc Linh | 23021608 | Thiết kế HCI/UX; phụ trách kiểm thử khả dụng |
| Nguyễn Thị Hải Yến | 23021756 | Quản lý dự án; phát triển ứng dụng di động |
| Bùi Khánh An | 23021459 | Thu thập dữ liệu, huấn luyện mô hình học máy |

---

## Tóm tắt

EcoSort là ứng dụng Android hỗ trợ hộ gia đình phân loại rác thành ba nhóm theo Điều 75 Luật Bảo vệ môi trường 2020 [1]: **Rác tái chế**, **Rác thực phẩm** và **Rác sinh hoạt khác** (bao gồm chất thải nguy hại). Người dùng có thể nhập món đồ bằng ba cách: chụp ảnh, nói tên món hoặc chọn trong danh mục.

Hệ thống được thiết kế theo kiến trúc hai tầng. Tầng thứ nhất là mô hình MobileNetV3-Small [14] chạy trực tiếp trên điện thoại, nhận diện loại đồ vật trong 20 lớp. Tầng thứ hai là cơ sở tri thức dạng luật, quyết định nhóm rác và hỏi thêm người dùng về trạng thái sạch hay bẩn khi trạng thái đó làm thay đổi kết quả. Toàn bộ quá trình chạy ngoại tuyến.

Thiết kế giao diện dựa trên **8 nguyên tắc vàng của Shneiderman** [4], [6], kết hợp với các nguyên lý khả dụng [5], tiêu chuẩn ISO 9241 [8] và WCAG 2.1 AA [9], chân dung người dùng mục tiêu và hướng dẫn kỹ thuật của Bộ Tài nguyên và Môi trường [3].

Kết quả chính:
- Mô hình phiên bản 3 có kích thước 1,84 MB, đạt độ chính xác **80,71%** trên 20 lớp và **90,82%** khi quy về 3 nhóm rác, trên tập kiểm thử 425 ảnh không trùng vật thể với tập huấn luyện.
- Trên điện thoại Honor X6 ở chế độ máy bay, ứng dụng đạt **16/16 ca kiểm thử chức năng**. Thời gian suy luận p95 là **616,4 ms**; thời gian từ lúc chụp đến khi hiện kết quả p95 là **1.271 ms**.
- Mã nguồn ứng dụng vượt qua phân tích tĩnh, **70/70** bài kiểm thử tự động; cơ sở tri thức vượt qua **10/10** nhóm kiểm tra.
- Kiểm thử khả dụng với người dùng thật đang được tiến hành (mục 5.3).

---

## Chương 1. Đặt vấn đề và mục tiêu

### 1.1. Bối cảnh và căn cứ pháp lý

Từ ngày 01/01/2022, Luật Bảo vệ môi trường số 72/2020/QH14 (Điều 75) [1] yêu cầu chất thải rắn sinh hoạt từ hộ gia đình, cá nhân phải được phân loại thành ba nhóm:

1. Chất thải rắn có khả năng tái sử dụng, tái chế.
2. Chất thải thực phẩm.
3. Chất thải rắn sinh hoạt khác; trong đó chất thải nguy hại sinh hoạt như pin, khẩu trang của người bệnh truyền nhiễm cần được để riêng.

Nghị định 45/2022/NĐ-CP (Điều 26) [2] quy định xử phạt hành chính đối với hành vi không phân loại hoặc không sử dụng bao bì đúng quy định. Công văn 9368/BTNMT-KSONMT ngày 02/11/2023 [3] ban hành hướng dẫn kỹ thuật phân loại và yêu cầu các địa phương triển khai chậm nhất ngày 31/12/2024.

### 1.2. Vấn đề

Khoảng cách giữa quy định và hành vi thực tế tại thùng rác gia đình còn lớn, xuất phát từ ba nguyên nhân:

- **Nhầm lẫn với vật liệu “nửa nạc nửa mỡ” và rác đặc thù Việt Nam.** Người dân thường xếp vỏ trứng, bã trà, bã cà phê vào rác thực phẩm, trong khi Công văn 9368 (mục 3.3.1) [3] xếp chúng vào rác sinh hoạt khác. Hộp xốp dính dầu mỡ, cốc trà sữa còn trân châu, hộp sữa giấy còn cặn thường bị bỏ vào nhóm tái chế, làm bẩn cả lô giấy và nhựa thu gom.
- **Bộ phân loại ảnh một tầng không đủ.** Các bộ dữ liệu phổ biến như TrashNet hay fritz1024 chỉ trả lời câu hỏi “Đây là đồ vật gì?”, không phân biệt được món đồ còn sạch hay đã dính thức ăn, và thiếu nhiều món quen thuộc ở Việt Nam như hộp xôi xốp, lá chuối gói bánh, cốc trà sữa ép màng.
- **Bối cảnh sử dụng khó khăn.** Người nội trợ đứng cạnh thùng rác với đôi tay ướt chỉ sẵn sàng dành khoảng 8–10 giây cho một lần tra cứu. Người cao tuổi gặp khó khăn với chữ nhỏ và độ tương phản thấp. Bếp và tầng hầm chung cư thường có kết nối mạng yếu hoặc không có mạng.

### 1.3. Mục tiêu và phạm vi

EcoSort được phát triển theo định hướng **ưu tiên ngoại tuyến (offline-first)**, với năm mục tiêu:

1. **Tách nhận diện khỏi luật phân loại.** Mô hình chỉ nhận ra loại đồ vật; cơ sở tri thức kết hợp hộp thoại làm rõ trạng thái quyết định nhóm rác theo Công văn 9368 [3]. Khi quy định thay đổi, nhóm chỉ cần cập nhật bộ luật mà không phải huấn luyện lại mô hình.
2. **Hoạt động ngoại tuyến hoàn toàn.** Mô hình, bộ luật, tìm kiếm tiếng Việt có dấu và không dấu, nhận dạng giọng nói, đọc kết quả thành tiếng và nhật ký hiệu năng đều chạy trên thiết bị Android 8.0 trở lên.
3. **Bảo đảm trợ năng theo WCAG 2.1 AA [9].** Tương phản màu tối thiểu 4,5:1, vùng chạm tối thiểu 48 dp, chế độ Chữ lớn tự đọc kết quả bằng tiếng Việt, và màn hình dự phòng khi độ tin cậy của mô hình thấp.
4. **Đánh giá mô hình không rò rỉ dữ liệu.** Dữ liệu được chia theo vật thể vật lý, để các ảnh chụp cùng một vật không xuất hiện đồng thời ở tập huấn luyện và tập kiểm thử.
5. **Giải thích được và tiếp nhận phản hồi.** Sử dụng bản đồ Grad-CAM [15] để minh họa vùng mô hình chú ý; cho phép người dùng báo kết quả sai.

**Ngoài phạm vi phiên bản MVP:** ứng dụng iOS, máy chủ riêng và nhận dạng nhiều vật trong cùng một ảnh.

---

## Chương 2. Phân tích yêu cầu và nghiên cứu người dùng

### 2.1. Chân dung người dùng

Từ các buổi phỏng vấn khám phá, nhóm xác định bốn nhóm người dùng mục tiêu:

**Bảng 2.1. Chân dung người dùng và hàm ý thiết kế**

| Mã | Nhóm người dùng | Hành vi và khó khăn chính | Hàm ý thiết kế |
|---|---|---|---|
| P1 | Người nội trợ (chị Lan, 34 tuổi) | Bếp chật, tay thường bẩn; ngại rửa hộp dính dầu mỡ; lúng túng với bao bì nhiều lớp (hộp sữa giấy, hộp xốp, màng bọc); nản lòng khi thấy xe thu gom đổ chung | Hoàn tất dưới 8–10 giây; chỉ dẫn ngắn về mức độ cần tráng rửa và cách xử lý khi không rửa |
| P2 | Nhân viên văn phòng (22–55 tuổi) | Sử dụng smartphone thành thạo; không muốn tra bảng dài; ngại phát âm thanh nơi công sở | Mở ứng dụng → chụp → xem kết quả ngay; tắt đọc thành tiếng theo mặc định; điểm thưởng chỉ mang tính phụ trợ |
| P3 | Người có ý thức bảo vệ môi trường | Phân loại có chọn lọc nhưng chưa đều; không biết nộp pin cũ ở đâu; khó tra cứu khi thiếu sáng hoặc ngại giơ camera | Nhiều cách nhập (chụp, nói, danh mục); thẻ cảnh báo riêng cho chất thải nguy hại |
| P4 | Người cao tuổi (bác Tâm, 62 tuổi) | Viễn thị, khó đọc văn bản hành chính dày đặc; dễ quên tên các nhóm rác | Chế độ Chữ lớn (chữ phóng to 1,375 lần, nút cao tối thiểu 64 dp), tự đọc câu kết luận ngắn; danh mục để chọn thay vì phải nhớ tên |

Bốn chân dung trên được tổng hợp từ các phiên phỏng vấn mô phỏng nhằm hình thành giả thuyết thiết kế. Hiệu quả sử dụng với người dùng thật được đánh giá riêng tại mục 5.3.

### 2.2. User Stories

Nhóm thống nhất năm User Stories cốt lõi cho phiên bản MVP:

- **US-01 (ưu tiên P0) – Nhận diện bằng camera, ngoại tuyến.** Hoạt động khi bật chế độ máy bay. Thời gian suy luận trên thiết bị p95 không quá 800 ms; tổng thời gian một lượt không quá 8 giây. Không đưa ra kết quả khi độ tin cậy dưới 0,60. *Ngưỡng suy luận ban đầu là 200 ms, được điều chỉnh sau khi đo trên thiết bị thật (mục 5.2).*
- **US-02 (P0) – Hộp thoại làm rõ trạng thái.** Với 14/20 lớp phụ thuộc trạng thái, hộp thoại xuất hiện trong vòng 300 ms, đặt tối đa một câu hỏi, người dùng chọn bằng một lần chạm và hoàn tất trong 5 giây.
- **US-03 (P0) – Trợ năng và giọng nói tiếng Việt.** Đọc kết quả bằng giọng tiếng Việt; tìm kiếm bằng giọng nói và tự nhận ra trạng thái sạch/bẩn trong câu nói; chế độ Chữ lớn; gợi ý tận dụng “Ngoài bỏ thùng” (bổ sung ở phiên bản 3.4).
- **US-04 (P1) – Báo kết quả sai.** Người dùng có thể báo kết quả sai; báo cáo được lưu ẩn danh trên thiết bị.
- **US-05 (P1) – Duy trì thói quen.** Ghi nhận chuỗi ngày phân loại và điểm thưởng (10 điểm mỗi lượt); dữ liệu điểm được ký bằng HMAC SHA-256 để chống chỉnh sửa thủ công.

### 2.3. Yêu cầu phi chức năng

**Bảng 2.2. Yêu cầu phi chức năng và mức đáp ứng**

| Yêu cầu | Ngưỡng | Hiện trạng (phiên bản 3.4) | Đánh giá |
|---|---|---|:-:|
| Nền tảng | Android 8.0+ (API 26–34), kiến trúc arm64-v8a | Đã chạy trên Honor X6 | Đạt |
| Kích thước mô hình | Dưới 5,0 MB | 1,84 MB | Đạt |
| Kích thước bộ cài đặt | Dưới 30 MB | Khoảng 28,5 MB | Đạt |
| Tương phản chữ/nền | Tối thiểu 4,5:1 [9] | Từ 5,13:1 đến 7,56:1 (Bảng 3.4) | Đạt |
| Vùng chạm | Tối thiểu 48 × 48 dp | 48 dp; 64 dp ở chế độ Chữ lớn | Đạt |
| Chia tập dữ liệu | Theo vật thể, không rò rỉ | Không có vật thể chung giữa các tập | Đạt |
| Độ chính xác 20 lớp | Tối thiểu 70% | 80,71% | Đạt |
| Macro F1 theo 3 nhóm | Tối thiểu 0,85 | 0,7495 | **Chưa đạt** |
| Lượng tử hóa mô hình | INT8 | FP16 | **Khác đặc tả** |

---

## Chương 3. Thiết kế giao diện và tương tác

### 3.1. Cơ sở thiết kế

#### 3.1.1. Các loại luật thiết kế

Theo Dix và cộng sự [5], luật thiết kế được chia thành ba loại theo mức độ khái quát [4]:

**Bảng 3.1. Ba loại luật thiết kế**

| Loại | Đặc điểm | Ví dụ |
|---|---|---|
| **Nguyên lý (Principles)** | Trừu tượng; tính khái quát cao, độ tin cậy thấp | Learnability, Flexibility, Robustness [5] |
| **Hướng dẫn (Guidelines)** | Mang tính khuyến nghị, khái quát; áp dụng rộng | 8 nguyên tắc vàng của Shneiderman [6], 7 nguyên lý của Norman [7] |
| **Tiêu chuẩn (Standards)** | Do tổ chức quốc gia, quốc tế ban hành; độ tin cậy cao, phạm vi hẹp | ISO 9241 [8] (khả dụng gồm hiệu quả, hiệu suất và sự hài lòng), WCAG 2.1 [9] |

Bên cạnh đó, **mẫu thiết kế HCI (HCI patterns)** ghi lại các lời giải đã thành công cho những vấn đề lặp lại trong một bối cảnh cụ thể [4], [5].

Ba nhóm nguyên lý hỗ trợ tính khả dụng [5] gồm:
- **Learnability (tính dễ học):** khả năng dự đoán, khả năng tổng hợp, tính quen thuộc, khả năng khái quát hóa, tính nhất quán.
- **Flexibility (tính linh hoạt):** quyền chủ động trong hội thoại, đa luồng, chuyển giao tác vụ, khả năng thay thế, khả năng tùy biến.
- **Robustness (tính vững chắc):** khả năng quan sát, khả năng phục hồi, khả năng đáp ứng, mức độ phù hợp với tác vụ.

#### 3.1.2. Tám nguyên tắc vàng và nguồn gốc

Tám nguyên tắc vàng do Ben Shneiderman đề xuất [6] thuộc nhóm hướng dẫn (golden rules & heuristics) [4]. Đây là các quy tắc khái quát, thường được dùng làm danh sách kiểm tra khi thiết kế. Mỗi nguyên tắc cụ thể hóa một hoặc nhiều nguyên lý khả dụng ở trên [5].

**Bảng 3.2. Tám nguyên tắc vàng và nguyên lý gốc**

| # | Nguyên tắc | Nội dung | Nguyên lý gốc |
|:-:|---|---|---|
| 1 | Hướng tới tính nhất quán (Strive for consistency) | Tình huống giống nhau thì thao tác, thuật ngữ, màu sắc và bố cục giống nhau | Learnability: nhất quán, khái quát hóa |
| 2 | Cho phép người dùng thường xuyên dùng lối tắt (Enable frequent users to use shortcuts) | Giảm số bước cho người đã quen | Flexibility: thay thế, tùy biến |
| 3 | Cung cấp phản hồi có thông tin (Offer informative feedback) | Mỗi hành động đều có phản hồi rõ ràng, tương xứng với mức độ quan trọng | Robustness: quan sát, đáp ứng; Learnability: tổng hợp |
| 4 | Thiết kế hội thoại có điểm kết thúc (Design dialogs to yield closure) | Chuỗi thao tác có mở đầu, diễn biến và kết thúc rõ ràng | Learnability: dự đoán; Robustness: quan sát |
| 5 | Ngăn ngừa lỗi và xử lý lỗi đơn giản (Offer error prevention and simple error handling) | Thiết kế để khó mắc lỗi; khi có lỗi thì hướng dẫn cách khắc phục | Robustness: phục hồi; Flexibility: chuyển giao tác vụ |
| 6 | Cho phép đảo ngược hành động (Permit easy reversal of actions) | Dễ dàng quay lại trạng thái trước, giúp người dùng yên tâm thử | Robustness: phục hồi |
| 7 | Hỗ trợ người dùng làm chủ (Support internal locus of control) | Người dùng điều khiển hệ thống, không bị hệ thống áp đặt | Flexibility: quyền chủ động trong hội thoại |
| 8 | Giảm tải trí nhớ ngắn hạn (Reduce short-term memory load) | Hiển thị thông tin để người dùng nhận ra thay vì phải nhớ lại | Learnability: quen thuộc, dự đoán |

#### 3.1.3. Căn cứ thiết kế của EcoSort

Thiết kế EcoSort dựa trên năm căn cứ, tương ứng với các loại luật thiết kế nêu trên:

**Bảng 3.3. Năm căn cứ thiết kế**

| Căn cứ | Loại luật | Vai trò trong thiết kế |
|---|---|---|
| Tám nguyên tắc vàng của Shneiderman [6] | Hướng dẫn | Danh sách kiểm tra chính cho luồng tương tác: chụp → hỏi → kết quả, lối thoát, phản hồi, lối tắt (mục 3.7) |
| Nguyên lý khả dụng [5], nguyên lý của Norman [7], Gestalt, định luật Fitts, mô hình tinh thần | Nguyên lý | Lý giải bố cục, kích thước nút, thứ tự thông tin và trình tự “nhận ra món → quan sát đặc điểm → biết cách bỏ” |
| ISO 9241 [8], WCAG 2.1 AA [9] | Tiêu chuẩn | Xác định các ngưỡng cụ thể: tương phản, kích thước vùng chạm, khả năng phóng to chữ, đọc thành tiếng |
| Chân dung người dùng và User Stories | Đầu vào thiết kế | Xác định người dùng và bối cảnh sử dụng (Chương 2) |
| Luật BVMT 2020 [1] và Công văn 9368 [3] | Ràng buộc nội dung | Xác định ba nhóm rác, câu hỏi làm rõ trạng thái, cảnh báo chất thải nguy hại |

Quá trình thiết kế được thực hiện theo vòng lặp: kiểm thử bản mẫu giấy → bản mẫu tương tác phiên bản 2 và đánh giá chuyên gia → bản mẫu phiên bản 3 → thử nghiệm trên điện thoại thật → hoàn thiện ứng dụng phiên bản 3.4.

### 3.2. Luồng tương tác hai tầng

Nếu để mô hình học sâu đoán thẳng nhóm rác, kết quả dễ sai hoàn toàn khi món đồ sạch và bẩn trông giống nhau. Vì vậy EcoSort tách thành hai tầng:

- **Tầng nhận diện:** mô hình trả về loại đồ vật và độ tin cậy trong khoảng từ 0 đến 1. Tầng này không phân biệt sạch hay bẩn.
- **Tầng tri thức:** áp dụng một ngưỡng tin cậy duy nhất là 0,60, tách riêng nhánh chất thải nguy hại, và chỉ hỏi người dùng khi câu trả lời làm thay đổi cách xử lý.

Thứ tự ra quyết định:
1. Món đồ thuộc chất thải nguy hại → hiện thẻ cảnh báo đỏ ngay, không hỏi thêm.
2. Độ tin cậy dưới 0,60 → hiện màn “Chưa nhận ra món này”, gợi ý tối đa ba món có khả năng nhất; thao tác chính là tìm trong danh mục, thao tác phụ là chụp lại.
3. Độ tin cậy từ 0,60 trở lên và món đồ phụ thuộc trạng thái → hiện hộp thoại làm rõ trạng thái.
4. Các trường hợp còn lại → hiện thẻ kết quả.

Kết quả mở từ danh mục được xem là tra cứu, không phải lượt quét. Vì vậy thẻ kết quả khi đó có nút “Quay lại màn hình chính”, không có nút báo sai, không cộng điểm và không ghi vào lịch sử.

**[CHÈN HÌNH]** Hình 1: Luồng tương tác hai tầng của EcoSort với ngưỡng tin cậy 0,60

> **Ghi chú chèn ảnh (xóa sau khi chèn):** chưa có ảnh dùng được, cần vẽ lại. Sơ đồ trong Report.docx cũ đã lỗi thời: ghi “ecosort_v2” (nay là phiên bản 3), nút “Gõ tên” (nay là “Danh mục”), hộp thoại có “Không chắc” (ứng dụng chưa có lựa chọn này), và nhánh “5/20 lớp” thiếu lớp pin nguy hại. Có thể vẽ lại theo 4 bước ở mục 3.2, hoặc lấy sơ đồ Mermaid ở mục 3 của `docs/hci/user_flow_v2.md` rồi sửa “Sai rồi” thành “Báo sai”.

### 3.3. Bảng màu đạt chuẩn WCAG 2.1 AA

Ở giai đoạn đầu, các màu phổ thông cho chữ trắng có độ tương phản thấp: cam #FF9800 chỉ đạt 2,16:1 và xanh lá #4CAF50 đạt 2,78:1, đều dưới ngưỡng 4,5:1 của WCAG 2.1 AA [9], gây khó đọc với người cao tuổi. Nhóm chuyển sang bốn màu đậm hơn và kiểm tra tự động độ tương phản của chúng.

**Bảng 3.4. Bảng màu nhóm rác**

| Nhóm / cảnh báo | Màu ban đầu (tương phản) | Màu sử dụng | Tương phản với chữ trắng |
|---|---|---|---|
| Rác tái chế | #FF9800 (2,16:1) | Cam #C2410C | 5,18:1 (AA) |
| Rác thực phẩm | #4CAF50 (2,78:1) | Xanh lá #2E7D32 | 5,13:1 (AA) |
| Rác sinh hoạt khác | — | Xám #4B5563 | 7,56:1 (AAA) |
| Chất thải nguy hại | — | Đỏ #B42318 | 6,57:1 (AA) |

Công văn 9368 [3] không quy định màu thùng rác thống nhất trên toàn quốc; mỗi địa phương và đơn vị thu gom sử dụng màu khác nhau. Do đó, màu trong ứng dụng chỉ dùng để nhận diện nhóm trên giao diện và luôn đi kèm tên nhóm. Các câu hướng dẫn và câu đọc thành tiếng chỉ dùng tên nhóm, không nhắc tới màu thùng.

### 3.4. Kiểm thử bản mẫu giấy

Ở Sprint 1, nhóm áp dụng kỹ thuật bản mẫu giấy [12] theo hình thức Wizard-of-Oz: một thành viên đóng vai “máy tính”, thay các tờ giấy màn hình theo thao tác của người dùng. Ba người tham gia gồm U1 (nội trợ, 33 tuổi), U2 (sinh viên, 21 tuổi) và U3 (cán bộ hưu trí, 63 tuổi, viễn thị), thực hiện tổng cộng 9 lượt kịch bản.

- **Kết quả:** hoàn thành 9/9 lượt (100%); thời gian quyết định trung bình trên hộp thoại làm rõ là 3,8 giây (mục tiêu không quá 5 giây); ghi nhận 2 lần ngập ngừng ở U1 và U3.
- **Ba điều chỉnh thiết kế:**
  1. Gộp hai câu hỏi riêng (đã sạch chưa, còn thức ăn không) thành một câu hỏi với hai lựa chọn đối lập, tránh quá tải khi người dùng đang cầm rác.
  2. Bổ sung lời nhắc đổ cơm, đá, trân châu vào rác thực phẩm trước khi bỏ hộp xốp hoặc cốc nhựa.
  3. Tách câu đọc thành tiếng ngắn gọn khỏi phần giải thích dài, phục vụ người cao tuổi.

**[CHÈN HÌNH]** Hình 2: Bản mẫu giấy sử dụng trong kiểm thử Sprint 1

> **Ghi chú chèn ảnh (xóa sau khi chèn):** repo không có ảnh buổi Paper Test. Nếu nhóm có ảnh chụp các tờ giấy hoặc buổi thử thì chèn vào; nếu không có thì xóa hình này và đánh lại số các hình phía sau.

### 3.5. Bản mẫu phiên bản 2 và đánh giá Heuristic Walkthrough

Với bản mẫu tương tác phiên bản 2, nhóm áp dụng phương pháp Heuristic Walkthrough [11]: kết hợp Cognitive Walkthrough qua năm kịch bản (K1–K5) với đánh giá theo 10 nguyên lý của Nielsen [10]. Người đánh giá là các thành viên trong nhóm; kết quả này tách biệt với kiểm thử người dùng thật.

- **Đã khắc phục trong bản mẫu:** chuyển từ ba mức ngưỡng (50% / 75%) về một ngưỡng duy nhất 0,60; bổ sung nút bật đèn ở màn dự phòng; tăng độ đậm của chữ phụ để độ tương phản tăng từ 4,12:1 lên 5,27:1 [9]; sửa lỗi tìm kiếm tiếng Việt không dấu.
- **Vấn đề cần theo dõi:** màn “Tách làm 3 phần” cho ly trà sữa chưa thống nhất với bộ luật (bộ luật yêu cầu hỏi trạng thái); hai món phỏng đoán ở màn dự phòng có thể khiến người dùng chọn nhầm.

**[CHÈN HÌNH]** Hình 3: Giao diện bản mẫu phiên bản 2

> **Ghi chú chèn ảnh (xóa sau khi chèn):** chưa có ảnh sẵn. Mở `docs/hci/ecosort_prototype_v2.html` bằng trình duyệt, thu cửa sổ về chiều rộng khoảng 360 px, rồi chụp 2–3 màn (camera, hỏi trạng thái, kết quả) và ghép thành một hình.

### 3.6. Bản mẫu phiên bản 3 và điều chỉnh sau thử nghiệm trên điện thoại

Ở vòng thiết kế tiếp theo, nhóm đánh giá ứng dụng theo năm nguyên lý và xây dựng bản mẫu phiên bản 3:

**Bảng 3.5. Năm nguyên lý áp dụng cho bản mẫu phiên bản 3**

| Nguyên lý | Quyết định thiết kế |
|---|---|
| Gestalt (nguyên tắc gần nhau) | Đặt ba cách nhập Nói · Chụp · Danh mục trên cùng một dải ở cuối màn hình, mỗi biểu tượng có nhãn chữ |
| Lý thuyết trí nhớ (nhận biết và nhớ lại) | Gắn nhãn cho cả ba cách nhập; cho phép tìm bằng tên quen thuộc, kể cả không dấu; giữ tên món trên màn kết quả |
| Lý thuyết chú ý | Kết quả chiếm toàn màn hình; tên nhóm là chữ lớn nhất, việc cần làm đặt ngay bên dưới; căn cứ pháp lý thu gọn trong mục “Vì sao?” |
| Định luật Fitts | Nút chụp đặt ở giữa, đường kính 76 px; nút chính trên màn kết quả cao tối thiểu 56 px |
| Mô hình tinh thần [7] | Trình tự nhận ra món → quan sát đặc điểm → biết cách bỏ; câu hỏi và nhãn lựa chọn lấy từ cùng một quy tắc |

**Thử nghiệm trên điện thoại thật.** Trong một lần thử, người dùng chụp một củ khoai; ứng dụng nhận nhầm thành túi ni-lông và mở hộp thoại hỏi sạch hay bẩn mà không có lối thoát. Người dùng buộc phải chọn một đáp án sai, và sai sót lan sang số lượt và điểm thưởng. Từ tình huống này và các lần thử khác, nhóm điều chỉnh:
- Bổ sung nút **Chụp lại**, **Báo sai** và nút **✕** cho hộp thoại; hộp thoại cũng đóng được khi chạm ra ngoài hoặc bấm nút Quay lại, mà không ghi nhận lượt quét.
- Khi người dùng nói, hiện bảng “Đang nghe…” cùng chữ nhận được theo thời gian thực; chỉ xử lý khi người dùng nói xong, mỗi lượt chỉ mở một kết quả.
- So khớp giọng nói theo nguyên từ và giữ dấu tiếng Việt; khi chưa rõ thì hiện danh sách “Ý bạn là món nào?”.
- Đổi thông báo độ tin cậy thấp từ “Chưa nhìn rõ… bật đèn Flash” (luôn cho rằng ảnh mờ) thành “Chưa nhận ra món này”, kèm ba món gợi ý.
- Khi người dùng báo sai, ứng dụng xin lỗi và mở ngay danh mục để người dùng tự tra.

**Phiên bản 3.4:**
- Nút “Gõ tên” được đổi thành **Danh mục**: hiển thị sẵn 20 loại rác, có bộ lọc theo nhóm (Tất cả · Tái chế · Thực phẩm · Rác khác · Nguy hại) và không tự bật bàn phím.
- Bổ sung khung **Ngoài bỏ thùng** dưới hàng nút: một dòng gợi ý tận dụng (tối đa 70 ký tự) và nút **Xem cách làm / Ẩn bớt** để mở phần chi tiết (tối đa 300 ký tự). Khung này có ở 14 trường hợp; không xuất hiện với chất thải nguy hại và bao bì còn bẩn.
- Chỉ giữ một nút **Nghe**: câu đọc gồm hướng dẫn chính, sau đó là gợi ý “Ngoài bỏ thùng”; không đọc phần chi tiết.

Các hình 4 đến 12 minh họa giao diện phiên bản 3.4 trên điện thoại Honor X6.

**[CHÈN HÌNH]** Hình 4: Màn hình camera chính với ba cách nhập Nói · Chụp · Danh mục

> **Ghi chú chèn ảnh (xóa sau khi chèn):** `docs/evaluation/screenshots/01_camera_home.png` (khung ngắm đang hướng vào chai nhựa, thanh dưới có Nói · Chụp · Danh mục). Ảnh có chấm đỏ quay màn hình ở đầu ảnh; có thể cắt bỏ thanh trạng thái.

**[CHÈN HÌNH]** Hình 5: Hộp thoại làm rõ trạng thái cho thùng bìa carton, với các nút ✕, Báo sai và Chụp lại

> **Ghi chú chèn ảnh (xóa sau khi chèn):** `docs/evaluation/screenshots/02a_clarification_dialog.jpg` (câu hỏi “Bìa carton này có sạch khô hay bị dính dầu mỡ thức ăn?”, hai lựa chọn có hình minh họa).

**[CHÈN HÌNH]** Hình 6: Khung “Ngoài bỏ thùng” trên thẻ kết quả: (a) thùng bìa carton sạch được xếp vào Rác tái chế; (b) khung được mở rộng với rau củ quả

> **Ghi chú chèn ảnh (xóa sau khi chèn):** (a) `docs/evaluation/screenshots/02b_result_recyclable.jpg`; (b) `docs/evaluation/screenshots/14_keep_expanded.png`. Đặt hai ảnh cạnh nhau. Nếu cần thêm một ví dụ Rác tái chế khác thì dùng `13_keep_box.jpg` (lon nhôm).

**[CHÈN HÌNH]** Hình 7: Cùng một món cho kết quả khác nhau theo trạng thái: (a) ứng dụng hỏi hộp sữa giấy đã tráng sạch chưa; (b) chọn “Còn cặn sữa” thì kết quả là Rác sinh hoạt khác

> **Ghi chú chèn ảnh (xóa sau khi chèn):** (a) `docs/evaluation/screenshots/03a_result_dirty.jpg` (hộp thoại); (b) `docs/evaluation/screenshots/03b_result_dirty.jpg` (thẻ kết quả xám). Lưu ý: file 03a là ảnh hộp thoại, không phải ảnh kết quả.

**[CHÈN HÌNH]** Hình 8: Chụp pin máy tính đã qua sử dụng: (a) khung ngắm; (b) thẻ cảnh báo chất thải nguy hại “Để riêng, không bỏ lẫn”

> **Ghi chú chèn ảnh (xóa sau khi chèn):** (a) `docs/evaluation/screenshots/06a_result_hazard_battery.jpg`; (b) `docs/evaluation/screenshots/06b_result_hazard_battery.jpg`. Nếu chỉ chèn một ảnh thì dùng 06b.

**[CHÈN HÌNH]** Hình 9: Màn hình “Chưa nhận ra món này” khi chụp pin tiểu AA: (a) khung ngắm; (b) ba gợi ý, trong đó lon nhôm đứng đầu

> **Ghi chú chèn ảnh (xóa sau khi chèn):** (a) `docs/evaluation/screenshots/07a_low_confidence.jpg`; (b) `docs/evaluation/screenshots/07b_low_confidence.jpg`. Hình này cũng minh họa lỗi O-3 ở mục 5.2 (pin tiểu bị nhận giống lon nhôm).

**[CHÈN HÌNH]** Hình 10: Danh mục rác: (a) danh sách 20 loại; (b) bộ lọc Nguy hại còn 2 loại; (c) tìm kiếm “hộp sữa”

> **Ghi chú chèn ảnh (xóa sau khi chèn):** (a) `docs/evaluation/screenshots/16a_catalog.png`; (b) `docs/evaluation/screenshots/16b_filter_hazard.png`; (c) `docs/evaluation/screenshots/11_catalog_accent.png`. Ba ảnh có kích thước khác nhau, nên chỉnh cùng chiều cao khi ghép.

**[CHÈN HÌNH]** Hình 11: Nhập bằng giọng nói: bảng “Đang nghe…” hiển thị câu “giấy báo cũ” theo thời gian thực

> **Ghi chú chèn ảnh (xóa sau khi chèn):** `docs/evaluation/screenshots/12_voice_asr.png`

**[CHÈN HÌNH]** Hình 12: Bật chế độ Chữ lớn: ứng dụng thông báo đã bật chữ to và tự động đọc kết quả

> **Ghi chú chèn ảnh (xóa sau khi chèn):** `docs/evaluation/screenshots/10_elderly_mode.jpg` (màn camera với thông báo “Đã bật Chế độ Người cao tuổi”). Ảnh này chưa cho thấy rõ chữ được phóng to; nên chụp thêm một thẻ kết quả khi đang bật Chữ lớn để minh họa rõ hơn.

### 3.7. Áp dụng tám nguyên tắc vàng vào EcoSort

Bảng 3.6 đối chiếu từng nguyên tắc vàng [6] với thiết kế cụ thể của EcoSort.

**Bảng 3.6. Thể hiện của tám nguyên tắc vàng trong EcoSort**

| # | Nguyên tắc | Thể hiện trong EcoSort | Minh họa |
|:-:|---|---|:-:|
| 1 | Nhất quán | Mỗi nhóm rác giữ nguyên màu, tên và biểu tượng ở mọi màn hình. Thẻ kết quả luôn theo thứ tự Nhóm → Việc cần làm → Vì sao?. Thanh điều khiển luôn gồm Nói · Chụp · Danh mục, có nhãn chữ. Hướng dẫn chỉ dùng tên nhóm, không dùng màu thùng. | Hình 4, 6, 7 |
| 2 | Lối tắt | Món đồ rõ ràng chỉ cần một lần chạm; món cần hỏi trạng thái cần hai lần chạm. Khi người dùng nói “hộp giấy, còn sạch”, ứng dụng không hỏi lại. Danh mục hỗ trợ gõ không dấu và lọc theo nhóm. Nút “Quét món khác” đưa người dùng trở lại camera ngay. | Hình 10 |
| 3 | Phản hồi có thông tin | Tên nhóm là chữ lớn nhất trên thẻ kết quả. Chất thải nguy hại có thẻ đỏ riêng. Bảng “Đang nghe…” hiển thị chữ nhận được theo thời gian thực. Khi độ tin cậy thấp, ứng dụng nói rõ “Chưa nhận ra món này” kèm ba gợi ý. Nút Nghe đọc kết quả. Dòng “Chuỗi N ngày · N điểm” cho biết tiến độ. Thời gian từ lúc chụp tới khi có kết quả p95 là 1,27 giây. | Hình 8, 9, 11 |
| 4 | Hội thoại có điểm kết thúc | Luồng chính: Chụp → (Hỏi trạng thái) → Kết quả → Quét món khác; bấm “Quét món khác” thì lượt quét được ghi nhận và cộng điểm. Kết quả tra từ danh mục kết thúc bằng “Quay lại màn hình chính” và không cộng điểm. | Hình 6, 7 |
| 5 | Ngăn ngừa và xử lý lỗi | Hộp thoại làm rõ trạng thái được dùng cho 14/20 loại rác trước khi đưa ra kết luận. Ngưỡng 0,60 ngăn việc đoán bừa. Pin được chuyển thẳng tới cảnh báo nguy hại. Tìm kiếm có dấu so khớp đúng dấu (“vỏ” không trả về “vở”). Chất thải nguy hại không kèm gợi ý tái sử dụng. Khi người dùng báo sai, ứng dụng mở danh mục để tra lại. | Hình 5, 7, 9 |
| 6 | Đảo ngược hành động | Nút “Đổi câu trả lời” trên thẻ kết quả; việc đổi được cập nhật vào cùng lượt quét nên không cộng điểm hai lần. Hộp thoại đóng được bằng nút ✕, chạm ra ngoài hoặc nút Quay lại mà không ghi nhận lượt. Các nút “Chụp lại” và “Báo sai” dùng khi ứng dụng nhận nhầm. | Hình 5, 6 |
| 7 | Người dùng làm chủ | Người dùng tự chọn cách nhập. Đọc thành tiếng tắt theo mặc định và chỉ tự bật khi người dùng chọn chế độ Chữ lớn. Ứng dụng không tự chuyển sang món phỏng đoán thứ hai khi nhận sai. Danh mục không tự bật bàn phím. Khi người dùng từ chối quyền camera, danh mục vẫn sử dụng được. | Hình 10, 12 |
| 8 | Giảm tải trí nhớ | Nút “Gõ tên” được đổi thành “Danh mục” để người dùng chọn trong 20 loại thay vì phải nhớ tên. Các lựa chọn trạng thái có hình minh họa. Tên món luôn hiển thị trên kết quả. Mỗi loại rác chỉ hỏi tối đa một câu. Câu đọc ngắn, việc cần làm đứng trước, gợi ý đứng sau. | Hình 5, 10 |

**Nhận xét:**
- Hai nguyên tắc được thể hiện rõ nhất là **ngăn ngừa lỗi** (thông qua hộp thoại làm rõ trạng thái) và **giảm tải trí nhớ** (thông qua danh mục).
- Lỗi nghiêm trọng nhất phát hiện khi thử nghiệm trên điện thoại (hộp thoại không có lối thoát, mục 3.6) vi phạm đồng thời nguyên tắc 5, 6 và 7, và đã được khắc phục.
- Một số thiết kế có trong bản mẫu nhưng **chưa được triển khai** trong ứng dụng: lựa chọn “Không chắc” (chọn phương án an toàn) trong hộp thoại, mục “Hay được tra”, và lưới 10 loại vật liệu kèm gợi ý dễ nhầm.
- **Vấn đề còn mở:** danh mục nên lọc theo nhóm rác (như ứng dụng hiện tại) hay theo vật liệu (như bản thiết kế luồng, vì người dùng thường chưa biết nhóm). Hai phương án cần được so sánh khi kiểm thử với người dùng.

**Bảng 3.7. Mức đáp ứng tám nguyên tắc vàng (đánh giá của nhóm trên phiên bản 3.4)**

| # | Nguyên tắc | Mức đáp ứng | Cần cải thiện |
|:-:|---|---|---|
| 1 | Nhất quán | Đạt phần lớn | Làm tối nền phía sau hộp thoại (các nút phía sau vẫn sáng); thống nhất cách viết hoa trong nhãn lựa chọn |
| 2 | Lối tắt | Đạt phần lớn | Bổ sung mục “Hay được tra” |
| 3 | Phản hồi có thông tin | Đạt | Kiểm tra với trình đọc màn hình và giọng đọc trên nhiều thiết bị |
| 4 | Hội thoại có điểm kết thúc | Đạt | — |
| 5 | Ngăn ngừa và xử lý lỗi | Đạt phần lớn | Bổ sung lựa chọn “Không chắc” |
| 6 | Đảo ngược hành động | Đạt | — |
| 7 | Người dùng làm chủ | Đạt | — |
| 8 | Giảm tải trí nhớ | Đạt phần lớn | Bổ sung lưới loại vật liệu và gợi ý dễ nhầm |

Đây là đánh giá chuyên gia của nhóm trên một thiết bị, chưa phải kết quả đo với người dùng thật.

---

## Chương 4. Xây dựng hệ thống

Hệ thống gồm ba phân hệ được phát triển song song và thống nhất danh sách 20 lớp rác:

- **Cơ sở tri thức:** bộ luật phân loại phụ thuộc trạng thái.
- **Học máy:** thu thập dữ liệu, huấn luyện và lượng tử hóa mô hình nhận diện.
- **Ứng dụng di động:** ứng dụng Android tích hợp mô hình và bộ luật.

**[CHÈN HÌNH]** Hình 13: Kiến trúc tổng thể của hệ thống EcoSort

> **Ghi chú chèn ảnh (xóa sau khi chèn):** chưa có ảnh, cần tự vẽ sơ đồ khối. Gợi ý: Học máy → mô hình `.tflite` → Ứng dụng; Cơ sở tri thức → bộ luật JSON → Ứng dụng; bên trong Ứng dụng: Camera / Giọng nói / Danh mục → Bộ phân loại → Cơ sở tri thức → Hộp thoại làm rõ → Thẻ kết quả (+ đọc thành tiếng, điểm thưởng, nhật ký hiệu năng).

### 4.1. Cơ sở tri thức phụ thuộc trạng thái

Bộ luật được lưu dưới dạng JSON, kiểm tra cấu trúc theo JSON Schema (Draft 2020-12). Với mỗi món đồ, nhóm rác được xác định bởi một hàm tất định:

> **Nhóm rác = F(loại đồ vật, đã sạch hay chưa, còn thức ăn hay không)**

Đặc điểm của bộ luật:
- 20 lớp rác với tổng cộng 34 nhánh trạng thái.
- 14 lớp cần hỏi trạng thái, 5 lớp cho kết quả ngay, 1 lớp mặc định là chất thải nguy hại (pin đã dùng).
- Khẩu trang y tế chuyển sang nhánh nguy hại khi là khẩu trang của người bệnh truyền nhiễm (Công văn 9368, mục 3.1.1 [3]).
- Mảnh vỡ được hỏi về **vật liệu** (thủy tinh hay gốm sứ) thay vì sạch hay bẩn.
- 9 lớp bao bì có nhánh nhắc người dùng tách thức ăn thừa sang Rác thực phẩm trước khi bỏ.
- 14 nhánh có gợi ý tận dụng “Ngoài bỏ thùng”.

Bộ luật được kiểm tra tự động với 10 nhóm kiểm tra và đạt toàn bộ: hợp lệ về cấu trúc; độ tương phản của bốn màu nhóm [9]; 20 lớp khớp với danh sách nhãn của mô hình; 80/80 lượt tra cứu trạng thái cho kết quả đúng; ánh xạ đúng các mục của Công văn 9368 [3]; tìm kiếm có dấu và không dấu; độ dài gợi ý “Ngoài bỏ thùng”; luật cho thức ăn thừa; và bản luật đóng gói trong ứng dụng trùng khớp với bản gốc.

**Bảng 4.1. Ma trận 20 lớp rác**

| # | Tên món | Hỏi? | Lựa chọn 1 | Lựa chọn 2 | Ghi chú |
|:-:|---|:-:|---|---|---|
| 0 | Chai nhựa PET | Có | Sạch → Tái chế | Bẩn → Rác khác | Tách thức ăn |
| 1 | Lon nhôm | Có | Sạch → Tái chế | Bẩn → Rác khác | — |
| 2 | Vỏ hộp sữa giấy | Có | Sạch → Tái chế | Bẩn → Rác khác | — |
| 3 | Cốc nhựa trà sữa | Có | Sạch → Tái chế | Bẩn → Rác khác | Tách thức ăn |
| 4 | Giấy báo cũ | Có | Sạch → Tái chế | Bẩn → Rác khác | — |
| 5 | Thùng bìa carton | Có | Sạch → Tái chế | Bẩn → Rác khác | Tách thức ăn |
| 6 | Chai thủy tinh | Có | Sạch → Tái chế | Bẩn → Rác khác | Tách thức ăn |
| 7 | Vỏ đồ hộp kim loại | Có | Sạch → Tái chế | Bẩn → Rác khác | Tách thức ăn |
| 8 | Rau củ quả héo hỏng | Không | Thực phẩm | — | — |
| 9 | Cơm canh thừa | Không | Thực phẩm | — | — |
| 10 | Bã trà, bã cà phê | Không | Rác khác | — | CV 9368, mục 3.3.1 [3] |
| 11 | Vỏ trứng | Không | Rác khác | — | CV 9368, mục 3.3.1 [3] |
| 12 | Lá chuối, lá dong gói bánh | Có | Sạch → Rác khác | Bẩn → Rác khác | Tách thức ăn |
| 13 | Hộp xốp đựng thức ăn | Có | Sạch → Rác khác | Bẩn → Rác khác | Tách thức ăn |
| 14 | Túi ni-lông | Có | Sạch → Tái chế | Bẩn → Rác khác | Tách thức ăn |
| 15 | Giấy ăn đã sử dụng | Không | Rác khác | — | — |
| 16 | Khẩu trang y tế đã dùng | Có | Dùng hằng ngày → Rác khác | Của người bệnh → Rác khác (nguy hại) | CV 9368, mục 3.1.1 [3] |
| 17 | Mảnh sành sứ, thủy tinh vỡ | Có | Thủy tinh → Tái chế | Gốm sứ → Rác khác | Hỏi vật liệu |
| 18 | Pin đã dùng | Không | Nguy hại | — | Nguy hại mặc định |
| 19 | Vỏ gói mì, bim bim | Có | Sạch → Rác khác | Bẩn → Rác khác | Tách thức ăn |

Với các lớp 12, 13 và 19, hai lựa chọn cho cùng một nhóm nhưng khác hướng dẫn xử lý (có hoặc không cần tách thức ăn thừa), vì vậy ứng dụng vẫn đặt câu hỏi.

### 4.2. Mô hình nhận diện trên thiết bị

#### 4.2.1. Dữ liệu

**Làm sạch dữ liệu mở.** Bộ dữ liệu mở fritz1024 được thu thập từ các trang web Trung Quốc, lẫn nhiều ảnh quảng cáo có watermark, ảnh dựng, ảnh trùng và ảnh gán sai lớp. Nhóm duyệt thủ công 10 lớp qua 12 vòng:
- Đã duyệt 5.017 ảnh, loại bỏ 2.643 ảnh (52,7%), giữ lại 1.815 ảnh.
- Lý do loại bỏ: sai nhãn 47,5%, watermark 33,6%, ảnh minh họa 8,3%, ảnh tách nền 5,5%, ảnh trùng 5,0%, ảnh mờ 0,1%.
- Hai lớp không đủ 200 ảnh do nguồn đã cạn: vỏ đồ hộp kim loại (126 ảnh) và khẩu trang y tế (89 ảnh).

**Dữ liệu chụp tại Việt Nam.** Mỗi vật thể được chụp từ 4–6 góc khác nhau và gán một mã vật thể riêng. Tổng cộng nhóm thu được **449 ảnh từ 90 vật thể**:
- 150 ảnh từ 30 vật thể cho 5 lớp thực phẩm, vỏ và bã.
- 299 ảnh từ 60 vật thể cho 5 lớp bao bì: hộp sữa giấy (15 vật thể), vỏ gói mì (15), túi ni-lông (14), cốc trà sữa (10), hộp xốp (6).

**Chia tập chống rò rỉ.** Dữ liệu được chia theo mã vật thể với tỷ lệ 70/15/15. Ở phiên bản 3, tổng cộng 2.664 ảnh được chia thành 1.849 ảnh huấn luyện, 390 ảnh kiểm định và 425 ảnh kiểm thử; không có vật thể nào xuất hiện ở hai tập khác nhau. 90 ảnh chụp tại Việt Nam (18 vật thể) được giữ riêng trong tập kiểm thử.

#### 4.2.2. Kiến trúc và huấn luyện

- **Kiến trúc:** MobileNetV3-Small [14] huấn luyện trước trên ImageNet, tích hợp bước tiền xử lý vào mô hình, đầu vào ảnh 224 × 224; lớp đầu ra có Dropout 0,25.
- **Cân bằng lớp:** trọng số lớp cân bằng, giới hạn tối đa 4,0.
- **Giai đoạn 1:** đóng băng mạng nền, huấn luyện 6 epoch với tốc độ học 10⁻³.
- **Giai đoạn 2:** tinh chỉnh 60 lớp trên cùng của mạng nền (giữ nguyên các lớp BatchNorm), tối đa 15 epoch với tốc độ học 10⁻⁴, giảm tốc độ học khi độ lỗi kiểm định ngừng giảm. Phiên bản 3 dừng sau 11 epoch.
- **Lượng tử hóa:** FP16 sau huấn luyện, kích thước 1,84 MB.

### 4.3. Ứng dụng di động

Ứng dụng được phát triển bằng Flutter, tổ chức theo Clean Architecture với các tầng: điều hướng và giao diện chung; tiện ích lõi (đọc thành tiếng, nhận dạng giọng nói, trợ năng, cài đặt, lưu trữ, đo hiệu năng); và các phân hệ chức năng (camera, bộ phân loại, cơ sở tri thức và danh mục, kết quả, phản hồi, lịch sử).

- **Suy luận:** sử dụng TensorFlow Lite với 4 luồng CPU. Ảnh chụp được giải mã, xoay đúng chiều theo thông tin EXIF, cắt vuông ở giữa cho khớp khung ngắm, rồi thu nhỏ về 224 × 224. Tệp mô hình được đóng gói không nén để nạp trực tiếp vào bộ nhớ.
- **Đa phương thức và trợ năng:** danh mục với tìm kiếm có dấu và không dấu, bộ lọc theo nhóm; nhận dạng giọng nói tiếng Việt có khả năng tự tách trạng thái sạch/bẩn trong câu nói; đọc kết quả thành tiếng khi người dùng bấm Nghe hoặc bật chế độ Chữ lớn.
- **Theo dõi và phản hồi:** chuỗi ngày và điểm thưởng (10 điểm mỗi lượt) được ký bằng HMAC SHA-256; báo cáo sai được lưu trên thiết bị và chưa gửi đi, nên ứng dụng không cần hỏi quyền chia sẻ dữ liệu; nhật ký hiệu năng ghi thời gian từng lần suy luận.
- **Kiểm tra chất lượng:** phân tích tĩnh không phát hiện vấn đề; 70/70 bài kiểm thử tự động đạt.
- **Đóng gói:** bộ cài đặt cho kiến trúc arm64-v8a, dung lượng khoảng 28,5 MB, cài đặt thủ công (chưa phát hành trên Google Play).

---

## Chương 5. Đánh giá và kết quả

### 5.1. Đánh giá mô hình

Cả ba phiên bản mô hình đều được đánh giá trên tập kiểm thử không trùng vật thể với tập huấn luyện.

**Bảng 5.1. So sánh ba phiên bản mô hình (trên tập kiểm thử của từng phiên bản)**

| Chỉ số | Phiên bản 1 (chỉ dữ liệu mở) | Phiên bản 2 (dữ liệu mở + Việt Nam) | Phiên bản 3 (dữ liệu mở đã làm sạch + Việt Nam) |
|---|---|---|---|
| Số ảnh huấn luyện / kiểm định / kiểm thử | 2.758 / 591 / 592 | 1.979 / 418 / 452 | 1.849 / 390 / 425 |
| Kích thước mô hình (FP16) | 1,84 MB | 1,84 MB | 1,84 MB |
| Độ chính xác 20 lớp | 68,92% | 78,98% | **80,71%** |
| Macro F1 20 lớp | 0,6969 | 0,7255 | **0,7423** |
| Độ chính xác 3 nhóm | 84,97% | 90,27% | **90,82%** |
| Macro F1 3 nhóm | **0,8248** | 0,7774 | 0,7495 |

Do ba phiên bản dùng tập kiểm thử khác nhau, Bảng 5.2 so sánh các phiên bản trên cùng một tập ảnh.

**Bảng 5.2. So sánh trên cùng tập ảnh**

| Tập đánh giá | Phiên bản 1 | Phiên bản 2 | Phiên bản 3 |
|---|---|---|---|
| Ảnh Việt Nam giữ riêng (90 ảnh, 18 vật thể), 20 lớp | 25,56% | **64,44%** | 62,22% |
| Ảnh Việt Nam giữ riêng, 3 nhóm | 61,11% | **74,44%** | 70,00% |
| Ảnh chưa từng dùng để huấn luyện cả hai phiên bản 2 và 3 (240 ảnh), 20 lớp | — | 74,17% | **76,67%** |
| Cùng tập 240 ảnh, 3 nhóm | — | **87,08%** | 85,83% |
| Chỉ ảnh dữ liệu mở chưa từng dùng (150 ảnh), 20 lớp | — | 80,00% | **85,33%** |

**Nhận xét:**
- **Ảnh chụp tại Việt Nam cải thiện rõ rệt.** Trên 90 ảnh Việt Nam giữ riêng, độ chính xác 20 lớp tăng 38,9 điểm phần trăm từ phiên bản 1 lên phiên bản 2. Các lớp bao bì tăng mạnh: hộp sữa giấy từ 4/15 lên 15/15, giấy ăn từ 0/10 lên 10/10, vỏ gói mì từ 1/15 lên 13/15, cốc trà sữa từ 1/10 lên 8/10.
- **Làm sạch dữ liệu mở** giúp phiên bản 3 tốt hơn trên ảnh dữ liệu mở chưa thấy (+5,3 điểm phần trăm trên 20 lớp), nhưng giảm nhẹ trên ảnh Việt Nam (−2,2 điểm phần trăm).
- **Các lớp thực phẩm còn yếu.** Trên tập kiểm thử phiên bản 3, rau củ quả không được nhận đúng ảnh nào (10 ảnh bị nhầm sang lá chuối và mảnh vỡ), cơm canh thừa đúng 5/10, hộp xốp đúng 1/5 (Hình 14). Nguyên nhân là nhóm đã thay hoàn toàn dữ liệu mở bằng 8–10 vật thể tự chụp, không đủ đa dạng về hình dạng.
- **Chưa đạt mục tiêu Macro F1 theo 3 nhóm** (0,7495 so với mục tiêu 0,85), dù độ chính xác 3 nhóm đạt 90,82%. Như Hình 15 cho thấy, nhóm Rác thực phẩm chỉ có 20 ảnh kiểm thử và 15 ảnh bị xếp nhầm vào Rác sinh hoạt khác.
- **Giải thích bằng Grad-CAM [15].** Trong 6 mẫu Grad-CAM của phiên bản 3, 2 mẫu dự đoán đúng (hộp sữa giấy 98,8%, thùng bìa carton 88,8%) với vùng chú ý nằm trên vật thể. 4 mẫu còn lại dự đoán sai, và vùng chú ý cho thấy nguyên nhân: với ảnh lon nhôm, mô hình nhìn vào ly bia bên cạnh và đoán là chai nhựa; với cốc trà sữa, mô hình nhìn vào phần thạch ở đáy cốc và đoán là chai thủy tinh. Điều này cho thấy mô hình còn bị ảnh hưởng bởi bối cảnh trong ảnh quảng cáo.

**[CHÈN HÌNH]** Hình 14: Ma trận nhầm lẫn 20 lớp của mô hình phiên bản 3 trên tập kiểm thử (425 ảnh, độ chính xác 80,7%)

> **Ghi chú chèn ảnh (xóa sau khi chèn):** `ml/reports/v3/confusion_matrix_20classes.png`. Không dùng ảnh trong Report.docx cũ (đó là phiên bản 2).

**[CHÈN HÌNH]** Hình 15: Ma trận nhầm lẫn khi quy về 3 nhóm rác theo Luật BVMT 2020 [1] (độ chính xác 90,8%, Macro F1 0,75)

> **Ghi chú chèn ảnh (xóa sau khi chèn):** `ml/reports/v3/confusion_matrix_3streams.png`

**[CHÈN HÌNH]** Hình 16: Bản đồ Grad-CAM của mô hình phiên bản 3: (a) hộp sữa giấy, dự đoán đúng; (b) thùng bìa carton, dự đoán đúng; (c) lon nhôm bị nhận nhầm thành chai nhựa, vùng chú ý nằm ở ly bia bên cạnh; (d) cốc trà sữa bị nhận nhầm thành chai thủy tinh, vùng chú ý nằm ở đáy cốc

> **Ghi chú chèn ảnh (xóa sau khi chèn):** thư mục `ml/reports/v3/gradcam_samples/`: (a) `gradcam_2_hop_sua_giay.png`; (b) `gradcam_5_thung_bia_carton.png`; (c) `gradcam_1_lon_nhom.png`; (d) `gradcam_3_coc_nhua_tra_sua.png`. Mỗi ảnh đã gồm ảnh gốc và bản đồ nhiệt. **Không** ghi chú thích kiểu “mô hình tập trung vào thân chai, thân lon” như Report.docx cũ: trong 6 ảnh v3, chỉ 2 ảnh dự đoán đúng. Hai ảnh còn lại (`gradcam_0_chai_nhua_pet.png` bị nhận thành lon nhôm, `gradcam_4_giay_bao_sach_vo.png` bị nhận thành đồ hộp kim loại) cũng là ca sai, không cần chèn.

### 5.2. Kiểm thử đầu-cuối trên thiết bị Android

Kiểm thử được thực hiện ngày 15/12/2026 trên điện thoại Honor X6 (Android 17, RAM 4 GB). **Chế độ máy bay được bật trong suốt buổi kiểm thử**, Wi-Fi và Bluetooth tắt; giọng đọc là Google TTS tiếng Việt.

**Kết quả chức năng:** 16/16 ca kiểm thử đạt, bao gồm: mở ứng dụng khi không có mạng; kết quả cho ba nhóm rác và chất thải nguy hại; màn “Chưa nhận ra món này”; đèn flash; đọc thành tiếng ở chế độ thường và chế độ Chữ lớn; tìm kiếm có dấu trong danh mục; nhập bằng giọng nói; khung Ngoài bỏ thùng; danh mục và bộ lọc. Giao diện tương ứng được minh họa ở Hình 4 đến Hình 12 và Hình 18.

**Bảng 5.3. Hiệu năng đo trên Honor X6 (30 lượt chụp thực tế)**

| Chỉ số | Giá trị | Tiêu chí | Kết quả |
|---|---|---|---|
| Thời gian suy luận p50 (gồm tiền xử lý ảnh) | 573,0 ms | — | — |
| Thời gian suy luận p95 (gồm tiền xử lý ảnh) | 616,4 ms | Không quá 800 ms | Đạt |
| Thời gian từ lúc chụp đến khi hiện kết quả, p95 | 1.271 ms | Không quá 8.000 ms | Đạt |
| Tỷ lệ lượt có độ tin cậy dưới 0,60 | 6/30 (20%) | — | Cần cải thiện |

**Bảng 5.4. Các quan sát trong quá trình kiểm thử**

| # | Quan sát | Mức độ | Hướng xử lý |
|---|---|---|---|
| O-1 | Ngưỡng ban đầu 200 ms không phù hợp với điện thoại tầm trung; p95 thực tế là 616,4 ms nhưng trải nghiệm vẫn mượt | Thông tin | Nâng ngưỡng lên 800 ms; nếu cần, tách riêng thời gian tiền xử lý và tối ưu sau |
| O-2 | 20% số lượt chụp có độ tin cậy dưới 0,60 | Trung bình | Ghi nhận các vật hay bị nhận kém để bổ sung ảnh thật |
| O-3 | **Pin tiểu AA/AAA bị nhận giống lon nhôm** (Hình 9), do lớp pin chỉ có ảnh từ nguồn mở (pin laptop, pin điện thoại, ắc quy); pin máy tính vẫn được nhận đúng (Hình 8) | **Cao**: chất thải nguy hại có thể bị bỏ vào thùng tái chế | Chụp bổ sung ảnh pin thật và huấn luyện lại; trước mắt hỏi thêm “Đây là lon hay pin?” khi pin nằm trong ba kết quả cao nhất |
| O-4 | Báo cáo sai chỉ được lưu trên thiết bị, chưa gửi về nhóm phát triển | Thông tin | Đồng bộ khi có máy chủ tiếp nhận |

**[CHÈN HÌNH]** Hình 17: Màn hình nhật ký hiệu năng sau 30 lượt chụp trên Honor X6

> **Ghi chú chèn ảnh (xóa sau khi chèn):** `docs/evaluation/screenshots/17_benmark.jpg` (tên file viết “benmark”, thiếu chữ “ch”). Ảnh hiển thị p50/p95 573,0 / 616,4 ms, tổng p95 1271 ms, 6 mẫu dưới 60%, khớp với Bảng 5.3.

**[CHÈN HÌNH]** Hình 18: Các nhóm rác còn lại trên thiết bị thật: (a) vỏ chuối được xếp vào Rác thực phẩm, kèm gợi ý ủ phân; (b) giấy ăn đã dùng được xếp vào Rác sinh hoạt khác

> **Ghi chú chèn ảnh (xóa sau khi chèn):** (a) `docs/evaluation/screenshots/04b_result_food.jpg`; (b) `docs/evaluation/screenshots/05b_result_residual.jpg`. Lưu ý: file 04a và 05 là ảnh khung ngắm, không phải ảnh kết quả.

**Giới hạn của lần kiểm thử:** chỉ thực hiện trên một thiết bị; nhận dạng giọng nói ngoại tuyến phụ thuộc gói ngôn ngữ của máy; thời gian suy luận đo được bao gồm cả tiền xử lý ảnh; ngưỡng hiệu năng được điều chỉnh dựa trên số đo của một thiết bị; chưa đo thời gian bắt đầu đọc thành tiếng; bộ cài đặt chưa qua kiểm duyệt của Google Play.

**Video minh họa (2–3 phút, quay ở chế độ máy bay):** [drive.google.com/drive/folders/14KvrM-niVWQjUhTCQKsrHTzOvI_gRiCc](https://drive.google.com/drive/folders/14KvrM-niVWQjUhTCQKsrHTzOvI_gRiCc)

### 5.3. Kiểm thử khả dụng với người dùng thật

> **[Cần bổ sung số liệu]**
> - Thông tin 8–10 người tham gia, trong đó 2–3 người từ 55 tuổi trở lên.
> - Thời gian hoàn thành tác vụ (mục tiêu dưới 15 giây) và tỷ lệ hoàn thành.
> - Điểm SUS [13] của từng người và điểm trung bình (mục tiêu từ 72 trở lên).
> - Tỷ lệ người dùng hiểu được bản đồ Grad-CAM [15] (mục tiêu từ 50% trở lên).
> - Kết quả các tác vụ kiểm chứng thiết kế: tìm danh mục khi không dùng camera; đổi câu trả lời sau khi chọn nhầm; nhắc lại cách xử lý pin sau khi xem kết quả; so sánh lọc danh mục theo nhóm và theo vật liệu.

**[CHÈN HÌNH]** Hình 19: Người dùng thao tác trên ứng dụng trong buổi kiểm thử khả dụng

> **Ghi chú chèn ảnh (xóa sau khi chèn):** chưa có ảnh trong repo. Chèn 2–3 ảnh từ buổi kiểm thử khả dụng, không để lộ mặt người tham gia. Nếu không có thì xóa hình này.

---

## Chương 6. Hạn chế, bài học và hướng phát triển

### 6.1. Hạn chế

1. **Thiếu đa dạng ở các lớp thực phẩm.** Việc thay hoàn toàn dữ liệu mở bằng 8–10 vật thể tự chụp khiến lớp rau củ quả và cơm canh thừa nhận diện rất kém trên ảnh mới. Khi số vật thể tự chụp dưới khoảng 25–30, nên kết hợp với dữ liệu mở thay vì thay thế.
2. **Pin tiểu dễ bị nhận nhầm thành lon nhôm.** Đây là hạn chế nghiêm trọng nhất về an toàn, vì chất thải nguy hại có thể bị bỏ vào thùng tái chế.
3. **Mô hình còn bị ảnh hưởng bởi bối cảnh ảnh.** Bản đồ Grad-CAM [15] cho thấy ở một số ca sai, mô hình chú ý vào vật thể bên cạnh (ly bia, phần thạch trong cốc) thay vì vật cần phân loại.
4. **Tiền xử lý chưa đồng nhất giữa huấn luyện và ứng dụng.** Ứng dụng cắt vuông ảnh ở giữa trước khi thu nhỏ, trong khi quy trình huấn luyện thu nhỏ trực tiếp ảnh chữ nhật về 224 × 224.
5. **Chưa đạt một số chỉ tiêu mô hình:** sử dụng lượng tử hóa FP16 thay vì INT8; Macro F1 theo 3 nhóm là 0,7495, dưới mục tiêu 0,85.
6. **Một số thiết kế chưa được triển khai:** lựa chọn “Không chắc”, mục “Hay được tra”, lưới loại vật liệu (mục 3.7).
7. **Thiếu dữ liệu theo địa phương:** điểm thu gom chất thải nguy hại và màu thùng của từng tỉnh, thành.
8. **Báo cáo sai chỉ lưu trên thiết bị,** chưa ghi lại nhãn đúng do người dùng chọn, nên chưa thể dùng để huấn luyện lại mô hình.
9. **Chưa có số liệu kiểm thử với người dùng thật;** các đánh giá thiết kế hiện tại là đánh giá chuyên gia.

### 6.2. Bài học

- **Tách nhận diện khỏi luật** giúp cập nhật nội dung nhanh: việc bỏ màu thùng khỏi toàn bộ câu hướng dẫn hay bổ sung gợi ý “Ngoài bỏ thùng” chỉ cần sửa bộ luật, không phải huấn luyện lại mô hình.
- **Thử nghiệm trên thiết bị thật phát hiện những lỗi mà bản mẫu không thể hiện:** hộp thoại không có lối thoát, giọng nói mở chồng hai màn hình, thông báo quy lỗi sai cho ảnh mờ. Các lỗi này lần lượt vi phạm nguyên tắc vàng 5, 6, 7 và 3 [6].
- **Ngưỡng hiệu năng nên dựa trên số đo thực tế** thay vì ước lượng: ngưỡng 200 ms ban đầu đã phải nâng lên 800 ms.
- **So sánh các phiên bản mô hình cần dùng cùng một tập ảnh**, vì độ chính xác trên các tập kiểm thử khác nhau không phản ánh đúng mức cải thiện.

### 6.3. Hướng phát triển

- Thu thập thêm ảnh thật cho pin tiểu, các lớp thực phẩm, hộp xốp, khẩu trang và vỏ đồ hộp kim loại; đồng bộ bước cắt vuông trong quy trình huấn luyện.
- Hỏi thêm người dùng khi hai lớp thuộc hai nhóm khác nhau cùng nằm trong ba kết quả cao nhất (ví dụ “Đây là lon hay pin?”).
- Mở rộng bộ luật lên khoảng 45 lớp, bao phủ danh mục của Công văn 9368 [3] (bóng đèn, thiết bị điện tử, đồ cồng kềnh). Các lớp mới có thể tra cứu qua danh mục mà không cần huấn luyện lại mô hình.
- Đánh giá lại phương án ba mức ngưỡng tin cậy (dưới 50%, 50–75%, từ 75%) khi có đủ dữ liệu độ tin cậy thực tế.
- Đồng bộ báo cáo sai về máy chủ, có xin phép người dùng trước lần gửi đầu tiên, và ghi lại nhãn đúng do người dùng chọn.
- Cho phép người dùng khai báo màu thùng rác tại nơi mình sống.

---

## Tài liệu tham khảo

[1] Quốc hội (2020). *Luật Bảo vệ môi trường số 72/2020/QH14*, Điều 75. https://vanban.chinhphu.vn/?pageid=27160&docid=202611

[2] Chính phủ (2022). *Nghị định 45/2022/NĐ-CP quy định về xử phạt vi phạm hành chính trong lĩnh vực bảo vệ môi trường*, Điều 26. https://vanban.chinhphu.vn/?pageid=27160&docid=206129

[3] Bộ Tài nguyên và Môi trường (2023). *Công văn 9368/BTNMT-KSONMT ngày 02/11/2023 về việc hướng dẫn kỹ thuật phân loại chất thải rắn sinh hoạt*. https://monre.gov.vn/VanBan/Lists/VanBanChiDao/DispForm.aspx?ID=2947

[4] Ngô Thị Duyên. *Chương 7: Design Rules*, bài giảng Tương tác Người – Máy, Khoa Công nghệ Thông tin, Trường Đại học Công nghệ, ĐHQGHN.

[5] Dix, A., Finlay, J., Abowd, G., Beale, R. (2004). *Human–Computer Interaction* (3rd ed.). Pearson.

[6] Shneiderman, B., Plaisant, C., et al. *Designing the User Interface: Strategies for Effective Human–Computer Interaction*. Pearson.

[7] Norman, D. (2013). *The Design of Everyday Things* (Revised ed.). Basic Books.

[8] ISO 9241-11:2018. *Ergonomics of human–system interaction – Part 11: Usability: Definitions and concepts*.

[9] W3C (2018). *Web Content Accessibility Guidelines (WCAG) 2.1*. https://www.w3.org/TR/WCAG21/

[10] Nielsen, J. (1994). *10 Usability Heuristics for User Interface Design*. Nielsen Norman Group. https://www.nngroup.com/articles/ten-usability-heuristics/

[11] Sears, A. (1997). Heuristic walkthroughs: Finding the problems without the noise. *International Journal of Human-Computer Interaction*, 9(3), 213–234.

[12] Rettig, M. (1994). Prototyping for tiny fingers. *Communications of the ACM*, 37(4), 21–27. DOI: 10.1145/175276.175288

[13] Brooke, J. (1996). SUS: A “quick and dirty” usability scale. In *Usability Evaluation in Industry* (pp. 189–194). Taylor & Francis.

[14] Howard, A., Sandler, M., Chu, G., et al. (2019). Searching for MobileNetV3. *Proceedings of the IEEE/CVF ICCV*, 1314–1324. DOI: 10.1109/ICCV.2019.00140

[15] Selvaraju, R. R., Cogswell, M., Das, A., et al. (2017). Grad-CAM: Visual explanations from deep networks via gradient-based localization. *Proceedings of the IEEE ICCV*, 618–626. DOI: 10.1109/ICCV.2017.74

---

## Phụ lục. Danh mục hình

| Hình | Tên hình | Mục |
|:-:|---|:-:|
| 1 | Luồng tương tác hai tầng của EcoSort với ngưỡng tin cậy 0,60 | 3.2 |
| 2 | Bản mẫu giấy sử dụng trong kiểm thử Sprint 1 | 3.4 |
| 3 | Giao diện bản mẫu phiên bản 2 | 3.5 |
| 4 | Màn hình camera chính với ba cách nhập Nói · Chụp · Danh mục | 3.6 |
| 5 | Hộp thoại làm rõ trạng thái cho thùng bìa carton | 3.6 |
| 6 | Khung “Ngoài bỏ thùng” trên thẻ kết quả | 3.6 |
| 7 | Cùng một món cho kết quả khác nhau theo trạng thái (hộp sữa giấy) | 3.6 |
| 8 | Chụp pin máy tính và thẻ cảnh báo chất thải nguy hại | 3.6 |
| 9 | Màn hình “Chưa nhận ra món này” khi chụp pin tiểu AA | 3.6 |
| 10 | Danh mục rác, bộ lọc Nguy hại và tìm kiếm | 3.6 |
| 11 | Nhập bằng giọng nói với bảng “Đang nghe…” | 3.6 |
| 12 | Bật chế độ Chữ lớn | 3.6 |
| 13 | Kiến trúc tổng thể của hệ thống EcoSort | 4 |
| 14 | Ma trận nhầm lẫn 20 lớp của mô hình phiên bản 3 | 5.1 |
| 15 | Ma trận nhầm lẫn theo 3 nhóm rác | 5.1 |
| 16 | Bản đồ Grad-CAM của mô hình phiên bản 3 | 5.1 |
| 17 | Màn hình nhật ký hiệu năng trên Honor X6 | 5.2 |
| 18 | Kết quả Rác thực phẩm và Rác sinh hoạt khác trên thiết bị thật | 5.2 |
| 19 | Người dùng thao tác trong buổi kiểm thử khả dụng | 5.3 |
