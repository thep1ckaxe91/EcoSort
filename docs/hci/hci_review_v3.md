# EcoSort · Đánh giá giao diện và đề xuất v3

**Ưu tiên sửa hộp thoại xác nhận trước khi chỉnh giao diện camera.** Nếu người dùng tra “kính vỡ”, app hỏi đúng về vật liệu nhưng hai nút lại mô tả sạch và bẩn. Chọn nhầm ở đây có thể đổi cả nhóm rác. Ưu tiên tiếp theo là cho kết quả một màn riêng để người dùng đọc được việc cần làm ngay sau khi chụp. [Hộp thoại Flutter](../../mobile/lib/features/result/clarification_dialog.dart) · [Quy tắc đang đóng gói trong app](../../mobile/assets/kb/rules.json)

Phạm vi gồm chụp, nói, tra tên, xác nhận và đọc kết quả. Nhận xét về app được rút từ mã Flutter. Prototype v2 là tài liệu đối chiếu. Năm nguyên lý dưới đây định hướng các quyết định thiết kế; hiệu quả với người dùng EcoSort cần được đo bằng thử nghiệm. [Prototype v2](ecosort_prototype_v2.html) · [Mở prototype v3](ecosort_prototype_v3.html)

## Năm nguyên lý và quyết định thiết kế

| Nguyên lý | Quan sát trong app hiện tại | Điều chỉnh trong v3 và cơ sở | Cách kiểm chứng với người dùng |
|---|---|---|---|
| **Gestalt** · gần nhau và cùng vùng | Kính lúp ở thanh đầu, mic và nút chụp ở đáy. Đèn flash lại đứng cùng hàng với hai cách nhập. | Đặt **Nói · Chụp · Gõ tên** trên cùng một dải, mỗi biểu tượng có nhãn ngay dưới. Ba nút cùng trả lời câu hỏi “đưa món đồ vào app bằng cách nào?”. Đưa thao tác bật đèn tới tình huống ảnh mờ. [Nguyên lý gần nhau](https://www.nngroup.com/articles/gestalt-proximity/) | Yêu cầu tra món đồ khi camera không dùng được. Ghi thao tác đầu tiên và người dùng có tự tìm thấy đường nhập tên hay không. |
| **Memory Theory** · nhận biết và nhớ lại | Người mới phải suy ra chức năng của mic, kính lúp. Khi đọc kết quả, tên món còn trên thẻ nhưng trạng thái đã chọn không có chỗ riêng để xem lại. | Viết nhãn cho cả ba cách nhập. Cho tìm bằng tên quen thuộc, kể cả không dấu. Giữ tên món trên kết quả, hiển thị lựa chọn trước trong “Vì sao?” và cho đổi câu trả lời tại chỗ. Người dùng có dấu hiệu để nhận ra đúng món và quyết định trước đó. [Nhận biết và nhớ lại](https://www.nngroup.com/articles/recognition-and-recall/) | Sau khi chọn “Dính dầu mỡ”, yêu cầu kiểm tra lại lý do rồi đổi sang hộp khô. Ghi số người phải quay về màn quét. |
| **Attention Theory** · chú ý có chọn lọc | Kết quả cao tối đa 45% màn hình. Lời nhắc chụp, khung ngắm và cụm camera vẫn hiển thị. Phần trăm tin cậy và trích dẫn cùng xuất hiện bên dưới hướng dẫn khi có dữ liệu. | Thay toàn bộ vùng camera bằng kết quả. Dùng tên nhóm làm tiêu đề lớn nhất, đặt việc cần làm ngay dưới. Cho cảnh báo nguy hại một tiêu đề rõ và nền riêng. Gấp căn cứ vào “Vì sao?”. Sự tương phản và thứ bậc chữ hướng sự chú ý theo nhiệm vụ hiện tại. [Thứ bậc thị giác](https://www.nngroup.com/articles/visual-hierarchy-ux-definition/) | Hiện kết quả pin trong 5 giây rồi che màn hình. Hỏi tự do “Bạn sẽ làm gì với viên pin?”. Ghi khả năng nhớ đúng việc thu gom riêng. |
| **Fitts’ Law** · khoảng cách và kích thước đích | Nút chụp 76 dp đã lớn. Tuy nhiên, khi đang cầm máy để chụp, chuyển sang tra tên đòi hỏi đưa ngón tay lên thanh đầu. | Giữ nút chụp ở giữa, đặt Gõ tên bên cạnh. Trong bản HTML, vòng chụp rộng 76 CSS px, nút chính ở kết quả cao ít nhất 56 CSS px, cả hàng lựa chọn đều bấm được. Đây là kích thước thiết kế cho bản mẫu; thời gian chạm còn phụ thuộc tư thế cầm và khoảng cách thực tế. [Định luật Fitts](https://www.nngroup.com/articles/fitts-law/) | Cầm máy một tay, bắt đầu với ngón cái ở nút chụp, rồi chuyển sang Gõ tên. Đo thời gian từ hiệu lệnh đến lần chạm đúng đầu tiên, số lần bấm nhầm và đổi tay. |
| **Mental Model** · mô hình tinh thần | Người dùng biết mảnh vỡ là kính hay sứ. App đã có câu hỏi phân biệt hai loại nhưng hai nút dùng chung nhãn sạch/bẩn. Khi tra tên, danh sách còn có thể hiện nhóm mặc định trước khi biết trạng thái. | Dùng trình tự **nhận ra món → quan sát đặc điểm → biết cách bỏ**. Lấy câu hỏi và nhãn từng lựa chọn từ cùng quy tắc. Kết quả tra cứu chỉ hiện tên món; pin đã dùng đi thẳng tới cảnh báo, mảnh vỡ mới cần hỏi vật liệu. [Mô hình tinh thần](https://www.nngroup.com/articles/mental-models/) | Cho tình huống vỡ bát sứ và vỡ cốc thủy tinh. Yêu cầu người dùng chọn theo vật đang cầm và giải thích quyết định. Đối chiếu nhánh họ chọn với vật liệu. |

## Thứ tự áp dụng vào Flutter

1. **Sửa nội dung quyết định.** Truyền danh sách nhánh của từng món vào hộp thoại, trả về đúng nhánh đã chọn. Hiển thị hai đáp án với trọng lượng thị giác ngang nhau. Nút xanh đặc ở lựa chọn đầu hiện dễ khiến người dùng hiểu đó là đáp án được khuyên chọn. Kiểm tra trước với mảnh vỡ và khẩu trang vì cả hai đều có lựa chọn đặc thù. [Luồng xử lý](../../mobile/lib/features/camera/camera_view.dart) · [Hộp thoại](../../mobile/lib/features/result/clarification_dialog.dart)
2. **Tách màn kết quả.** Dùng bố cục theo thứ tự tên món, nhóm rác, hướng dẫn, rồi Quét món khác. Giữ đọc to và thông báo cho trình đọc màn hình. Khi triển khai “Đổi câu trả lời”, cập nhật cùng lượt phân loại để số lượt và điểm không tăng hai lần. [Thẻ kết quả](../../mobile/lib/features/result/result_card.dart) · [Ghi nhận lượt](../../mobile/lib/features/camera/camera_view.dart)
3. **Sắp lại điều khiển và tra cứu.** Gộp ba cách nhập ở đáy, đưa điểm ra khỏi màn chụp. Đổi tiêu đề tra cứu thành “Bạn muốn phân loại món gì?”. Kiểm tra kích thước đích chạm, độ tương phản trên camera thật, vùng an toàn và bố cục khi mở bàn phím, bật chữ lớn. [Camera](../../mobile/lib/features/camera/camera_view.dart) · [Tra cứu](../../mobile/lib/features/knowledge_base/offline_search_sheet.dart)

## Phần nhìn kế thừa từ v2

Bản v3 dùng nền giấy ấm, khung ngắm tối và hình nét từ v2. Hai lựa chọn carton có hình hộp khô và hộp dính dầu để người dùng so với vật đang cầm. Với pin, “Để riêng, không bỏ lẫn” đứng đầu thẻ đỏ. Trong kịch bản ảnh mờ, Chụp lại là thao tác chính. Chọn mẫu ly trà sữa để so sánh hướng dẫn khi ly sạch và khi còn trân châu.

## Thử bản mẫu

Mở HTML trực tiếp trong trình duyệt. Mục **Kịch bản mô phỏng** nằm dưới khung app. Camera và nhận giọng nói dùng mẫu cố định; đọc hướng dẫn dùng giọng có sẵn của trình duyệt. Dữ liệu tìm kiếm là bản trích 20 lớp từ bộ quy tắc đi kèm app. [Mở prototype v3](ecosort_prototype_v3.html)

| Muốn kiểm tra | Thao tác | Dấu hiệu cần thấy |
|---|---|---|
| Hai trạng thái của một món | Chụp hộp carton, chọn khô, sau đó đổi sang dính dầu mỡ | Tên nhóm và hướng dẫn đổi cùng nhau |
| Câu hỏi khớp vật liệu | Gõ tên → nhập “kinh vo” → chọn món | Có hai lựa chọn kính và gốm sứ |
| Cảnh báo nổi bật | Chọn mẫu pin đã dùng → Chụp | Hiện ngay “Chất thải nguy hại” cùng hướng dẫn xử lý |
| Phục hồi ảnh mờ | Chọn mẫu ảnh mờ → Chụp → Bật đèn và chụp lại → Chụp | Trở lại khung ngắm với mẫu hộp rõ; Gõ tên cũng dùng được ngay ở màn lỗi |
| Lối vào bằng tiếng nói | Nói → chọn câu mẫu “Hộp pizza” | Đến cùng câu hỏi trạng thái như khi chụp hộp |

**Đã kiểm tra kỹ thuật** bằng Chromium headless ở chiều rộng 360 CSS px. Đã đi qua các luồng trong bảng, bật chữ lớn, mở 34 nhánh kết quả của 20 lớp và kiểm tra nội dung hướng dẫn cùng tràn ngang. Chưa đo độ dễ dùng trên điện thoại thật, độ chính xác nhận dạng, khả năng phát âm tiếng Việt hoặc mức cải thiện so với app.

**Đề xuất thử với người dùng.** Cho người dùng mới và người thường dùng chữ lớn thực hiện các tác vụ ở bảng năm nguyên lý trên cùng thiết bị. Chia thứ tự app hiện tại và v3 giữa người tham gia để giảm ảnh hưởng học trước. Ghi riêng tỷ lệ chọn đúng nhóm, thời gian tìm Gõ tên và số lần chạm nhầm. Với cảnh báo pin, ưu tiên khả năng nêu đúng hành động trước tốc độ hoàn thành.

## Bổ sung sau thử trên điện thoại thật (11/12/2026)

**Tình huống.** Chụp một củ khoai, app nhận thành “Túi ni-lông đi chợ” và mở ngay hộp thoại hỏi túi sạch hay bẩn. Hộp thoại không có nút thoát, chụp lại hay báo sai. Người dùng buộc phải chọn một đáp án sai, và nhầm lẫn còn lan sang lượt đếm và điểm.

| Vấn đề | Nguyên lý | Đề xuất | Trạng thái |
|---|---|---|---|
| Hộp thoại xác nhận không có lối ra | Kiểm soát của người dùng (Nielsen #3) | Thêm **Chụp lại** và **Không phải món này** ở cuối hộp thoại. Chọn “Không phải món này” thì mở Gõ tên, Chụp lại hoặc Nói tên | Đã sửa trong Flutter (2 nút) và prototype |
| Tên món app nhận ra là dòng chữ nhỏ nhất, người dùng không thấy app đã nhầm | Attention, thứ bậc thị giác | Đưa tên món lên đầu, chữ đậm, kèm nhãn “App nhận ra” và ảnh vừa chụp để so sánh | Prototype |
| Độ tin cậy 0,60–0,70 vẫn hỏi như thể chắc chắn | Mental Model, trạng thái hệ thống rõ ràng | Khi dưới ngưỡng “chắc chắn” thì hiện câu “App chưa chắc lắm…” để nút báo sai được chú ý | Prototype |
| Nút Chụp, Nói, Gõ tên vẫn sáng sau hộp thoại nhưng không bấm được | Gestalt, nhất quán | Làm tối nền mạnh hơn hoặc chuyển xác nhận thành màn riêng như prototype | Đề xuất |
| Viết hoa không đều, nhãn dài bị xuống dòng (“Túi dày, Sạch & Khô ráo”, “Dính bẩn / Ướt / Màng bọc thức ăn”) | Dễ đọc | Viết thường, nhãn ngắn: “Sạch, khô ráo”, “Dính bẩn hoặc ướt” | Đề xuất, cần sửa `rules.json` |
| Tiêu đề “Xác nhận trạng thái vật phẩm” xám nhạt, không cho thêm thông tin | Attention | Bỏ tiêu đề, để câu hỏi làm tiêu đề | Prototype |
| Chỉ thoát được hộp thoại bằng nút Chụp lại; muốn đóng để xem lại màn trước cũng phải giả vờ chụp lại | Kiểm soát của người dùng (Nielsen #3), Fitts | Thêm nút **✕** ở góc trên (nhãn “Đóng” cho trình đọc màn hình), cho chạm ra vùng tối bên ngoài và nút Back để đóng. Đóng chỉ quay về màn quét, không ghi lượt hay điểm, nên chạm nhầm không gây hậu quả | Đã sửa trong Flutter |
| Nói “pin tiểu” mở chồng hai màn: hộp thoại carton phía trên, kết quả pin phía dưới | Trạng thái hệ thống rõ ràng (Nielsen #1), Mental Model | Nguyên nhân: app xử lý cả kết quả nghe tạm (“pi…” khớp “Hộp pizza”). Chỉ xử lý khi người dùng nói xong câu và mỗi lượt nghe mở đúng một kết quả. Đổi lại kết quả hiện chậm hơn khoảng nửa giây | Đã sửa trong Flutter |
| Khi nói, không biết app đang nghe gì và khi nào nghe xong | Trạng thái hệ thống rõ ràng (Nielsen #1), Attention | Thay lời nhắc chụp bằng bảng “Đang nghe… nói tên món, vd “pin tiểu””, hiện chữ đang nghe được theo thời gian thực bằng chữ lớn; trình đọc màn hình đọc theo | Đã sửa trong Flutter |
| Nói câu chưa rõ thì app chọn bừa một món (“hộp” ra món đầu danh sách, “củ khoai” ra giấy báo cũ do bỏ dấu “củ” thành “cũ”) | Mental Model, nhận biết thay vì nhớ lại | So khớp theo nguyên từ, giữ dấu. Chỉ chọn thẳng khi nói trọn tên món hoặc hơn hẳn món khác. Nếu chưa rõ thì mở danh sách “App nghe được “…”. Ý bạn là món nào?”; nếu không khớp gì thì mở Gõ tên điền sẵn câu vừa nghe để sửa | Đã sửa trong Flutter |
| Rất nhiều lần chụp ra “Chưa nhìn rõ món đồ… bật đèn Flash” dù ảnh rõ | Mental Model, trạng thái hệ thống rõ ràng (Nielsen #1), giúp người dùng phục hồi lỗi (Nielsen #9) | Màn này gộp mọi lần độ tin cậy < 0,60 (ảnh mờ, món ngoài 20 lớp, model phân vân) và luôn đổ lỗi cho ảnh. Đổi thành “Chưa nhận ra món này”, hiện 3 món điểm cao nhất “Có phải là…?”, Gõ tên là nút chính, Chụp lại phụ, bật đèn chỉ là gợi ý nhỏ. App không còn kết luận ảnh mờ khi không đo độ mờ | Đã sửa trong Flutter |

**Bỏ màu thùng khỏi hướng dẫn.** Nhiều hướng dẫn trong `rules.json` ghi “thùng Rác tái chế (Màu Cam)”, “thùng Xám”, “Xanh lá”. Luật BVMT 2020 và CV 9368 quy định nhóm rác, không quy định màu thùng thống nhất toàn quốc. Mỗi địa phương và đơn vị thu gom dùng màu khác nhau, nên người dùng có thể tìm thùng xám trong khi khu nhà dùng thùng đen hoặc xanh. Đề xuất:

1. Hướng dẫn chỉ dùng tên nhóm: “Rác tái chế”, “Rác thực phẩm”, “Rác sinh hoạt khác”, “Chất thải nguy hại”. Prototype v3 đã lọc toàn bộ cụm màu trong 34 nhánh khi hiển thị và đọc to (hàm `plain()`).
2. Màu trong app chỉ là màu nhận diện nhóm trên giao diện; luôn đi kèm tên nhóm và biểu tượng, không ngụ ý màu thùng.
3. Về lâu dài: cho người dùng tùy chọn “Màu thùng ở nơi tôi ở” trong Cài đặt; chỉ khi đã chọn mới thêm màu vào hướng dẫn.
4. Cần sửa gốc trong `knowledge_base/rules.json` và `mobile/assets/kb/rules.json` (trường `actionable_instructions_vi`, `tts_readout_vi`) cùng `AppStrings.sampleInstructionsClean/Dirty`, thay vì lọc khi hiển thị.

**Kiểm tra trên prototype.** Kịch bản mô phỏng → “Củ khoai (app nhận nhầm thành túi ni-lông)” → Chụp. Cần thấy ảnh khoai cạnh tên “Túi ni-lông đi chợ”, cảnh báo chưa chắc, và hai nút Không phải món này · Chụp lại.

**Báo sai phải giúp được người dùng ngay.** Bản trước ghi “phản hồi ẩn danh để cải thiện độ chính xác”, nhưng `FeedbackRepository` chỉ lưu nhãn trên máy, không gửi đi. Nói thật điều đó trong hộp thoại xin phép lại khiến nút trông vô dụng. Cách xử lý: bỏ hộp thoại xin phép (chỉ lưu nhãn trên máy, không có ảnh hay dữ liệu cá nhân), bấm Báo sai thì app xin lỗi “Xin lỗi, app nhận nhầm. Bạn gõ tên món để tra nhé.” và mở ngay Gõ tên. Giá trị của nút với người dùng là tìm được món đúng, không phải lời hứa cải thiện app.

## Bổ sung v3.4 (15/12/2026): Ngoài bỏ thùng và Danh mục

**Bối cảnh.** Người dùng hỏi "ngoài bỏ thùng thì làm gì được với món này?" (bán ve chai, tái sử dụng, ủ phân). Thông tin này hữu ích nhưng không được làm loãng việc cần làm theo CV 9368. Dữ liệu nằm trong hai trường tùy chọn mới của `rules.json` (schema 1.2.0): `keep_tip_vi` (≤ 70 ký tự) và `keep_detail_vi` (≤ 300 ký tự), có ở 14 nhánh. [Thẻ kết quả](../../mobile/lib/features/result/result_card.dart) · [Danh mục](../../mobile/lib/features/knowledge_base/offline_search_sheet.dart)

| Quyết định | Nguyên lý | Lý do | Cách kiểm chứng với người dùng |
|---|---|---|---|
| **Khung Ngoài bỏ thùng** dưới hàng nút, 1 dòng gợi ý + nút **Xem cách làm / Ẩn bớt** | Attention, công bố dần (progressive disclosure) | Việc cần làm vẫn là thứ đầu tiên người dùng đọc. Phần chi tiết chỉ hiện khi người dùng muốn. Nền xám nhạt, không dùng xanh lá, để khỏi nhầm với nhóm Rác thực phẩm | Sau khi đọc kết quả chai PET, hỏi "Bỏ chai vào thùng nào?" và "Ngoài ra làm gì được?". Ghi số người trả lời sai câu đầu vì bị khung gợi ý thu hút |
| **Một nút Nghe**, câu đọc = `tts_readout_vi` + "Ngoài bỏ thùng: " + `keep_tip_vi`; **không đọc** `keep_detail_vi` | Memory Theory (trí nhớ ngắn hạn), Attention | Hai nút nghe bắt người dùng chọn trước khi biết nội dung. Câu đọc có cấu trúc cố định: việc cần làm trước, gợi ý sau; phần chi tiết quá dài để nhớ qua tai | Người lớn tuổi nghe một lần rồi nhắc lại việc cần làm. So độ dài câu đọc (14 nhánh có gợi ý: 105–170 ký tự, trung bình 132) với khả năng nhắc lại đúng |
| Nhánh nguy hại và bao bì còn bẩn **không có** khung | Mental Model, an toàn | Gợi ý tái sử dụng pin, hộp xốp bẩn có thể khiến người dùng giữ lại chất thải cần bỏ hoặc thu gom riêng | Kiểm tra bằng test tự động: các nhánh này không có khung, câu đọc chỉ có `tts_readout_vi` |
| Nút **Gõ tên → Danh mục**; màn "Chưa nhận ra món này" dùng **Tìm trong danh mục** | Memory Theory (nhận biết thay vì nhớ lại), Fitts | Nhãn "Gõ tên" đòi người dùng nhớ và gõ đúng tên. "Danh mục" cho thấy có sẵn danh sách 20 lớp để chọn; vẫn gõ được. Giữ vị trí cũ nên quãng di chuyển ngón tay không đổi | Yêu cầu tra "kính vỡ" khi không dùng camera. Đo thời gian tới lần chạm đúng và ghi người dùng gõ hay cuộn danh sách |
| **Chip lọc theo nhóm** Tất cả · Tái chế · Thực phẩm · Rác khác · Nguy hại; mở Danh mục không tự bật bàn phím | Gestalt (nhóm tương đồng), Attention | Rút danh sách 20 lớp còn vài món. Không bật bàn phím để người dùng thấy cả danh sách ngay | **Còn mở:** User Flow v2 mục 4.3 chọn theo vật liệu vì người dùng thường chưa biết nhóm. Cần so sánh hai cách lọc trong usability test tuần 13–15 |

**Đã kiểm tra kỹ thuật** bằng test Flutter (`mobile/test/keep_tip_and_catalog_test.dart`, 13 test): câu đọc đúng từng ký tự và không có phần chi tiết, khung mở và thu gọn được, chữ lớn 2.0× không tràn và nút cao ≥ 48 dp, lọc Nguy hại còn 2 món, tìm không dấu vẫn ra kết quả. **Chưa kiểm tra** trên điện thoại thật: giọng đọc tiếng Việt thật, TalkBack, độ tương phản đo bằng công cụ.

## Backlog (báo cáo giáo viên)

| # | Hạng mục | Lý do chưa làm | Việc cần làm khi có thời gian |
|---|---|---|---|
| B1 | Gửi phản hồi “báo sai” về nhóm phát triển | Hạn nộp gấp; chưa có máy chủ nhận dữ liệu | Chọn kênh (API riêng hoặc Firebase), gọi `exportPendingJson()` rồi `markSynced()` khi có mạng; thêm lại bước xin đồng ý trước lần gửi đầu tiên |
| B2 | Ghi món đúng do người dùng chọn | Báo cáo hiện ghi cố định `user_reported_incorrect`, không dùng được để huấn luyện | Lưu `correctedItemId` từ bước Gõ tên hoặc màn gợi ý (B3) |
| B3 | Gợi ý 2–3 món gần nhất sau khi bấm “Không phải món này” (đã làm cho màn “Chưa nhận ra món này”; còn lại hộp thoại xác nhận) | Cần sửa bộ phân loại để giữ thêm kết quả xếp hạng (không cần train lại) | Trả về top-3 trong `tflite_waste_classifier.dart`; hiển thị danh sách kèm Gõ tên, Chụp lại. Không tự nhảy sang món thứ 2 vì với vật ngoài 20 lớp món thứ 2 thường cũng sai |
| B4 | Gửi kèm ảnh khi báo sai | Ảnh có thể chứa thông tin riêng tư | Hỏi đồng ý riêng cho ảnh, chỉ gửi khi có B1 |
| B5 | ~~Bỏ màu thùng tận gốc trong `rules.json`~~ **Đã làm 11/12** | 62 câu hướng dẫn và câu đọc đã bỏ màu; `color_name_vi` giữ lại vì không hiển thị | Sửa `actionable_instructions_vi`, `tts_readout_vi` ở cả hai bản `rules.json` và `AppStrings.sampleInstructions*` |

Không đưa vào backlog: lớp “không xác định”, mở rộng lớp rau củ, thêm ảnh Việt Nam, tăng augmentation. Tất cả đều cần huấn luyện lại; nhóm đã quyết không train trong đợt này và lối thoát ở giao diện đã xử lý trường hợp nhận nhầm.
