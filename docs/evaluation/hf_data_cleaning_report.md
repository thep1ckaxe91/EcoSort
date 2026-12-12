## 1. Mục tiêu và phạm vi

Ảnh `fritz1024` được crawl từ web Trung Quốc, nên trong đó lẫn nhiều ảnh không phù hợp: ảnh sản phẩm của shop có watermark hoặc chữ quảng cáo, ảnh render hay ảnh chụp màn hình, ảnh trùng nhau, và cả vật thể thuộc lớp khác (ví dụ chai thủy tinh nằm trong folder chai nhựa). Nếu đưa nguyên các ảnh này vào train, model sẽ học theo nhiễu, đồng thời domain gap so với ảnh rác chụp thật tại Việt Nam càng lớn.

Báo cáo này chỉ xét 10 lớp có dữ liệu HF được duyệt bằng mắt:

| idx | item_id                      | HF folder     |
| --- | ---------------------------- | ------------- |
| 00  | `chai_nhua_pet`            | 192           |
| 01  | `lon_nhom`                 | 117           |
| 04  | `giay_bao_sach_vo`         | 164, 185, 199 |
| 05  | `thung_bia_carton`         | 198           |
| 06  | `chai_lo_thuy_tinh`        | 56, 98        |
| 07  | `do_hop_kim_loai`          | 140, 129      |
| 11  | `vo_trung`                 | 12            |
| 16  | `khau_trang_y_te`          | 231           |
| 17  | `manh_gom_su_thuy_tinh_vo` | 234, 209      |
| 18  | `pin_da_qua_su_dung`       | 252, 255      |

10 lớp còn lại không nằm trong phạm vi Issue #15, và trong PR này dữ liệu HF của chúng không thay đổi.

## 2. Phương pháp

### 2.1 Cơ chế trong pipeline

- `bootstrap_dataset.py --hf-drop-list <csv>` bỏ các ảnh có trong drop list. Bộ lọc chạy **sau** bước `rng.shuffle` (seed 42) và **trước** bước cắt `[: max_per_class + 15]`. Nhờ đó, ảnh đã duyệt giữ nguyên thứ tự, chỗ trống được bù bằng ứng viên kế tiếp, và trạng thái `rng` của các lớp phía sau không đổi.
- `--hf-relabel-list <csv>` chuyển ảnh đã duyệt sang đúng lớp. Ảnh bị bỏ khỏi lớp gốc, rồi được nối vào **sau** các ứng viên của lớp đích, nên chỉ lấp chỗ mà lớp đích không tự đủ ảnh.
- Hai file CSV được kiểm tra chặt: sai header, `item_id` lạ, `reason` ngoài enum, tên file sai định dạng hoặc dòng trùng đều dẫn tới `ValueError`, nên lỗi gõ không thể âm thầm giữ lại ảnh xấu. Unit test nằm trong `ml/tests/test_local_vn_loader.py` (23 test).
- Mapping `ITEM_TO_HF_FOLDERS` được giữ nguyên. Chỉ cần bỏ một folder là số ứng viên thay đổi, kéo theo thứ tự shuffle của mọi lớp phía sau bị xáo lại. Riêng folder 129 thì toàn bộ 304/304 ảnh đã bị loại qua drop list.

### 2.2 Quy trình duyệt

1. Chạy bootstrap để tải cache về `ml/datasets/raw/<idx>_<item>/`.
2. Dựng contact sheet có đánh số cho các ảnh **chưa duyệt**, rồi duyệt sơ bộ bằng mắt trên sheet.
3. Dùng `md5sum` để tìm ảnh trùng từng byte. Ảnh gần giống nhau vẫn phải soi bằng mắt. Với mỗi nhóm trùng, giữ bản đẹp nhất và ghi các bản còn lại.
4. Ghi vào drop list, mỗi ảnh một dòng với một lý do. Chạy lại bootstrap có cờ, rồi chỉ duyệt các ảnh mới được tải để bù.
5. Lặp lại tới khi mọi lớp có đủ 200 ảnh sạch hoặc HF hết ảnh. Tổng cộng có **12 vòng**: vòng 1–6 cho cả 10 lớp, vòng 7–12 chủ yếu cho lớp giấy. Sau vòng 6, mọi ảnh đã tải về `raw/` đều đã được xem, kể cả ảnh dự phòng không vào manifest.
6. Giữa các vòng, tiêu chí `stock_cutout` được nới lỏng (mục 2.3). Toàn bộ 853 ảnh từng bị đánh `stock_cutout` đã được duyệt lại, trong đó **686 ảnh được gỡ khỏi drop list**.

### 2.3 Định nghĩa lý do

| reason           | Tiêu chí                                                                                                                                                                 |
| ---------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `wrong_label`  | Vật thể không thuộc lớp, ví dụ chai thủy tinh trong `chai_nhua_pet` hoặc bìa hồ sơ carton trong `giay_bao_sach_vo`                                         |
| `duplicate`    | Trùng hoặc gần trùng với một ảnh khác trong cùng lớp                                                                                                             |
| `watermark`    | Có watermark, logo shop hoặc chữ quảng cáo đè lên ảnh                                                                                                             |
| `illustration` | Ảnh render, hình vẽ, ảnh chụp màn hình, bản scan hoặc bản vẽ khuôn hộp (die-line)                                                                             |
| `stock_cutout` | Vật thể đã bị tách nền bằng phần mềm, nằm trên nền ô caro (trong suốt), hoặc là ảnh ghép. **Ảnh chụp thật trên nền trơn thì được giữ** |
| `blurry`       | Mờ hoặc nhòe đến mức không nhận ra vật thể                                                                                                                       |

Khi một ảnh dính nhiều lỗi, chỉ ghi một lý do theo thứ tự ưu tiên: `wrong_label` > `duplicate` > `watermark` > `illustration` > `stock_cutout` > `blurry`.

### 2.4 Quy ước ranh giới lớp

- `khau_trang_y_te`: loại khẩu trang vải, giữ mọi loại khẩu trang dùng một lần.
- `chai_lo_thuy_tinh`: loại ly, cốc thủy tinh (`drinkware`) và bình hoa, chỉ giữ chai và lọ.
- `vo_trung`: giữ ảnh thấy rõ vỏ trứng. Loại trứng đã bóc, trứng rán, trứng luộc chín và món ăn.
- `manh_gom_su_thuy_tinh_vo`: loại đồ gốm sứ còn nguyên (`intact_ceramic`).
- Hộp sắt tây đựng thực phẩm (sữa bột, cháo, cá hộp) thuộc `do_hop_kim_loai`, không thuộc `lon_nhom`. Từ 70 ảnh `food_tin` trong folder 117, chọn ra 55 ảnh đủ sạch đưa vào `hf_relabel_list.csv`. 15 ảnh còn lại không được chuyển vì có watermark, là ảnh ghép, hình vẽ có kích thước, hoặc không phải hộp kim loại.

## 3. Thống kê Raw → Dropped → Kept

- **Kho HF:** tổng số ảnh trong các folder HF của lớp.
- **Raw:** số ảnh đã tải về `raw/` và đã được duyệt. Không tính các bản sao của ảnh relabel.
- **Dropped:** số dòng của lớp đó trong `hf_drop_list.csv`. **% loại** = Dropped / Raw.
- **Kept:** số ảnh `source=hf_fritz1024` của lớp đó trong `manifest.csv`.
- **Unused** = Raw − Dropped − Kept (không tính ảnh relabel). Đây là ảnh hợp lệ còn dư ra ngoài giới hạn 200.

| Lớp                         |           Kho HF |             Raw |     wrong_label |     watermark |  illustration |  stock_cutout |     duplicate |      blurry |         Dropped |         % loại |                  Kept |        Unused |
| ---------------------------- | ---------------: | --------------: | --------------: | ------------: | ------------: | ------------: | ------------: | ----------: | --------------: | --------------: | --------------------: | ------------: |
| `chai_nhua_pet`            |              509 |             433 |             127 |            52 |             6 |             9 |             0 |           1 |             195 |           45,0% |                   200 |            38 |
| `lon_nhom`                 |              880 |             445 |             139 |            46 |            22 |             6 |            11 |           1 |             225 |           50,6% |                   200 |            20 |
| `giay_bao_sach_vo`         |            2.521 |             878 |             347 |           198 |            86 |            27 |             5 |           0 |             663 |           75,5% |                   200 |            15 |
| `thung_bia_carton`         |            1.179 |             750 |              31 |           266 |            91 |            24 |            32 |           0 |             444 |           59,2% |                   200 |           106 |
| `chai_lo_thuy_tinh`        |            1.644 |             430 |              96 |            37 |             5 |            13 |             0 |           1 |             152 |           35,3% |                   200 |            78 |
| `do_hop_kim_loai` ⚠️     |              426 |             426 |             320 |            25 |             2 |             4 |             4 |           0 |             355 |           83,3% | 126 (71 + 55 relabel) |             0 |
| `vo_trung`                 |            1.186 |             316 |              45 |            35 |             1 |             3 |            17 |           0 |             101 |           32,0% |                   200 |            15 |
| `khau_trang_y_te` ⚠️     |              232 |             232 |              23 |            54 |             1 |            20 |            45 |           0 |             143 |           61,6% |                    89 |             0 |
| `manh_gom_su_thuy_tinh_vo` |              541 |             315 |              91 |             6 |             0 |             0 |             3 |           0 |             100 |           31,7% |                   200 |            15 |
| `pin_da_qua_su_dung`       |            2.433 |             792 |              36 |           168 |             6 |            39 |            16 |           0 |             265 |           33,5% |                   200 |           327 |
| **Tổng**              | **11.551** | **5.017** | **1.255** | **887** | **220** | **145** | **133** | **3** | **2.643** | **52,7%** |       **1.815** | **614** |

Tỷ lệ các lý do trên tổng số ảnh bị loại: `wrong_label` 47,5% · `watermark` 33,6% · `illustration` 8,3% · `stock_cutout` 5,5% · `duplicate` 5,0% · `blurry` 0,1%.

## 4. Nhận xét

**Lớp bẩn nhất**

- `do_hop_kim_loai` (83,3%): folder 129 chứa đồ gia dụng bằng nhôm chứ không phải đồ hộp, nên bị loại cả 304/304 ảnh. Toàn bộ 426 ảnh HF của lớp này đã được duyệt hết.
- `giay_bao_sach_vo` (75,5%): folder 199 chủ yếu là bìa hồ sơ và thùng carton (278 ảnh `wrong_label` thuộc nhóm cardboard), cộng thêm nhiều ảnh shop có watermark. Lớp này cần 12 vòng backfill mới đủ 200 ảnh.
- `khau_trang_y_te` (61,6%): folder chỉ có 232 ảnh, trong đó 45 ảnh trùng và 20 ảnh khẩu trang vải.
- `thung_bia_carton` (59,2%): đa phần là ảnh quảng cáo của xưởng sản xuất thùng, gồm 266 `watermark` và 91 `illustration`.

**Nhãn sai của HF có quy luật.** Các lỗi nhãn tập trung vào những cặp lớp dễ lẫn: chai thủy tinh nằm trong lớp chai nhựa (91 ảnh), hộp sữa giấy nằm trong lớp chai nhựa (22), hộp sắt tây nằm trong lớp lon nhôm (70), đồ gốm còn nguyên nằm trong lớp mảnh vỡ (89), sạc và pin dự phòng nằm trong lớp pin (24). Nếu không làm sạch, model sẽ bị dạy trực tiếp những cặp nhầm này. Một số cặp còn khác luồng rác theo `rules.json`, ví dụ pin (nguy hại) với sạc điện tử.

**Domain gap.** Sau khi làm sạch, ảnh HF giữ lại chủ yếu là ảnh chụp thật trên nền trơn, nên gần với cảnh người dùng đưa camera vào vật thể hơn so với ảnh quảng cáo. Tuy vậy, nhãn hàng và kiểu bao bì vẫn là của Trung Quốc, chưa đại diện cho bao bì đang bán tại Việt Nam.

## 5. Giới hạn và ngoại lệ đã chấp nhận

**Hai lớp không đủ 200 ảnh.** Kho HF của `do_hop_kim_loai` và `khau_trang_y_te` đã dùng hết. Bootstrap vẫn in `[WARN]` cho hai lớp này nhưng ghi manifest bình thường, vì ngưỡng dừng lỗi là dưới 50 ảnh. Các rủi ro kèm theo:

1. **Test set nhỏ.** Với group split 70/15/15, `khau_trang_y_te` chỉ còn khoảng 13 ảnh test và `do_hop_kim_loai` khoảng 19 ảnh. Recall theo lớp của hai lớp này dao động mạnh: với khẩu trang, sai 1 ảnh là lệch khoảng 7–8 điểm %.
2. **Nhầm khẩu trang có hệ quả nặng hơn.** `khau_trang_y_te` thuộc luồng rác khác và có điều kiện lây nhiễm. Cần theo dõi riêng hàng của lớp này trong confusion matrix, nhất là các ca bị nhầm sang lớp tái chế. Ngược lại, nhầm `do_hop_kim_loai` với `lon_nhom` không ảnh hưởng tới người dùng, vì cả hai đều là `recyclable`.
3. **Chưa có ảnh chụp tại Việt Nam** cho hai lớp này.

Chế độ train `v2` (`train_and_export.py`) đã dùng class weight cân bằng (trần 4.0) để bù mức lệch khoảng 2,2 lần giữa các lớp.

**Giới hạn của quy trình duyệt**

- Ảnh được duyệt trên contact sheet thu nhỏ khoảng 220px, nên lỗi `blurry` và ảnh gần trùng nhau có thể bị sót.
- Mỗi ảnh chỉ có một lượt duyệt, chưa đo độ đồng thuận giữa nhiều người duyệt.

**Khuyến nghị cho sprint sau**

- Bổ sung ảnh chụp tại Việt Nam qua `--local-vn-dir` cho `khau_trang_y_te` (khoảng 23 vật thể × 5 ảnh) và `do_hop_kim_loai` (khoảng 15 vật thể × 5 ảnh).
- Khi đánh giá, báo cáo kèm confusion matrix cho hai lớp này.

## 6. Tái lập

Môi trường: Python 3.12.3 (`ml/.venv`), seed `RANDOM_SEED = 42`, `MAX_PER_CLASS = 200`.

```bash
ml/.venv/bin/python ml/src/data/bootstrap_dataset.py \
  --hf-drop-list ml/src/data/hf_drop_list.csv \
  --hf-relabel-list ml/src/data/hf_relabel_list.csv
ml/.venv/bin/python ml/tests/test_local_vn_loader.py
```

Lệnh đếm bảng ở mục 3 (chạy sau lệnh bootstrap ở trên):

```bash
ml/.venv/bin/python - <<'EOF'
import csv
from collections import Counter, defaultdict
from pathlib import Path
R = ["wrong_label", "watermark", "illustration", "stock_cutout", "duplicate", "blurry"]
drops = defaultdict(Counter)
for r in csv.DictReader(open("ml/src/data/hf_drop_list.csv", encoding="utf-8")):
    drops[r["item_id"]][r["reason"]] += 1
relabel = {r["filename"]: r["to_item_id"] for r in csv.DictReader(open("ml/src/data/hf_relabel_list.csv", encoding="utf-8"))}
man = [r for r in csv.DictReader(open("ml/datasets/manifest.csv", encoding="utf-8")) if r["source"] == "hf_fritz1024"]
for d in sorted(Path("ml/datasets/raw").iterdir()):
    item = d.name[3:]
    if item not in drops:
        continue
    raw = sum(1 for f in d.glob("*.jpg") if relabel.get(f.name) != item)
    names = [Path(r["filepath"]).name for r in man if r["item_id"] == item]
    n_rel = sum(relabel.get(n) == item for n in names)
    dr = sum(drops[item].values())
    print(f"| `{item}` | {raw} | " + " | ".join(str(drops[item][x]) for x in R)
          + f" | {dr} | {dr / raw:.1%} | {len(names)} ({n_rel} relabel) | {raw - dr - (len(names) - n_rel)} |")
EOF
```
