#!/usr/bin/env python3
"""Unit and E2E split verification tests for Option-B local_vn dataset loading."""

from __future__ import annotations

import contextlib
import csv
import io
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "ml" / "src" / "data"))

import bootstrap_dataset  # noqa: E402
import group_split  # noqa: E402


def _write_solid_image(path: Path, fmt: str = "JPEG") -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.new("RGB", (32, 32), color=(46, 125, 50)).save(path, format=fmt)


class TestLocalVnLoader(unittest.TestCase):
    def setUp(self) -> None:
        self.labels = bootstrap_dataset.load_canonical_labels()

    def test_option_b_subfolder_walk_filters_and_isolates_object_ids(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            vn_dir = Path(tmp) / "local_vn"
            # Valid JPEGs + 1 corrupt .jpg + 1 .heic in yen_obj01
            for idx in range(3):
                _write_solid_image(vn_dir / "hop_sua_giay" / "yen_obj01" / f"IMG_{idx}.jpg")
            (vn_dir / "hop_sua_giay" / "yen_obj01" / "corrupt.jpg").write_bytes(b"not-a-jpeg")
            (vn_dir / "hop_sua_giay" / "yen_obj01" / "iphone.heic").write_bytes(b"heic")
            # Empty leaf folder should be ignored silently
            (vn_dir / "hop_sua_giay" / "yen_obj02").mkdir(parents=True, exist_ok=True)
            # Same leaf folder name across a different class must get distinct object_id
            for idx in range(2):
                _write_solid_image(vn_dir / "coc_nhua_tra_sua" / "yen_obj01" / f"shot_{idx}.png", fmt="PNG")

            records = bootstrap_dataset.collect_local_vn_samples(
                self.labels,
                local_vn_dir=vn_dir,
                repo_root=Path(tmp),
            )
            self.assertEqual(len(records), 5)

            milk_recs = [r for r in records if r.item_id == "hop_sua_giay"]
            cup_recs = [r for r in records if r.item_id == "coc_nhua_tra_sua"]
            self.assertEqual(len(milk_recs), 3)
            self.assertEqual(len(cup_recs), 2)
            self.assertEqual(milk_recs[0].object_id, "vn_hop_sua_giay_yen_obj01")
            self.assertEqual(cup_recs[0].object_id, "vn_coc_nhua_tra_sua_yen_obj01")
            self.assertNotEqual(milk_recs[0].object_id, cup_recs[0].object_id)
            self.assertEqual(milk_recs[0].session_id, "vn_yen")

    def test_option_a_flat_file_backwards_compatibility(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            vn_dir = Path(tmp) / "local_vn"
            _write_solid_image(vn_dir / "chai_nhua_pet" / "nam__obj03__sess02.jpg")
            records = bootstrap_dataset.collect_local_vn_samples(
                self.labels,
                local_vn_dir=vn_dir,
                repo_root=Path(tmp),
            )
            self.assertEqual(len(records), 1)
            self.assertEqual(records[0].object_id, "vn_chai_nhua_pet_obj03")
            self.assertEqual(records[0].session_id, "sess02")
            self.assertEqual(records[0].source, "local_vn")

    def test_select_replaced_classes_threshold(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            vn_dir = Path(tmp) / "local_vn"
            for obj_i in range(1, 11):
                _write_solid_image(vn_dir / "hop_sua_giay" / f"yen_obj{obj_i:02d}" / "a.jpg")
            for obj_i in range(1, 4):
                _write_solid_image(vn_dir / "la_chuoi_la_dong" / f"linh_obj{obj_i:02d}" / "a.jpg")

            records = bootstrap_dataset.collect_local_vn_samples(
                self.labels,
                local_vn_dir=vn_dir,
                repo_root=Path(tmp),
            )
            replaced = bootstrap_dataset.select_replaced_classes(records, min_vn_objects=8)
            self.assertEqual(replaced, {"hop_sua_giay"})

    def test_prefixed_class_folders_resolve_to_canonical_item_id(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            vn_dir = Path(tmp) / "local_vn"
            _write_solid_image(vn_dir / "Yen_hop_sua_giay" / "yen_obj01" / "obj_01_1.jpg")
            _write_solid_image(vn_dir / "Linh-la_chuoi_la_dong" / "linh_obj01" / "img1.jpg")
            _write_solid_image(vn_dir / "02_coc_nhua_tra_sua" / "yen_obj02" / "img2.jpg")
            # Unrelated suffix should still be ignored cleanly
            _write_solid_image(vn_dir / "hop_sua_giay_backup" / "yen_obj03" / "ignored.jpg")

            records = bootstrap_dataset.collect_local_vn_samples(
                self.labels,
                local_vn_dir=vn_dir,
                repo_root=Path(tmp),
            )
            self.assertEqual(len(records), 3)
            resolved = {r.item_id: (r.object_id, r.session_id) for r in records}
            self.assertEqual(
                resolved,
                {
                    "hop_sua_giay": ("vn_hop_sua_giay_yen_obj01", "vn_yen"),
                    "la_chuoi_la_dong": ("vn_la_chuoi_la_dong_linh_obj01", "vn_linh"),
                    "coc_nhua_tra_sua": ("vn_coc_nhua_tra_sua_yen_obj02", "vn_yen"),
                },
            )

    def test_e2e_group_shuffle_split_zero_leakage_on_option_b(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tmp_path = Path(tmp)
            vn_dir = tmp_path / "local_vn"
            for item_id in self.labels:
                for obj_i in range(1, 11):
                    for ang_i in range(3):
                        _write_solid_image(
                            vn_dir / item_id / f"yen_obj{obj_i:02d}" / f"ang_{ang_i}.jpg"
                        )

            records = bootstrap_dataset.collect_local_vn_samples(
                self.labels,
                local_vn_dir=vn_dir,
                repo_root=tmp_path,
            )
            self.assertEqual(len(records), 600)

            manifest = tmp_path / "manifest.csv"
            with manifest.open("w", encoding="utf-8", newline="") as f:
                writer = csv.writer(f)
                writer.writerow(["filepath", "class_index", "item_id", "object_id", "session_id", "source"])
                for r in records:
                    writer.writerow([r.filepath, r.class_index, r.item_id, r.object_id, r.session_id, r.source])

            report = group_split.run_group_split(
                manifest_path=manifest,
                splits_dir=tmp_path / "splits",
                report_path=tmp_path / "split_verification.json",
            )
            self.assertTrue(report["zero_leakage_verified"])
            self.assertEqual(report["overlap_train_val"], 0)
            self.assertEqual(report["overlap_train_test"], 0)
            self.assertEqual(report["overlap_val_test"], 0)
            self.assertEqual(report["classes_covered"], 20)
            self.assertEqual(report["total_images"], 600)


# 10 classes still sourced from fritz1024 (Issue #15); the others are replaced by local_vn photos.
HF_CLEANED_CLASSES: frozenset[str] = frozenset(
    {
        "chai_nhua_pet",
        "lon_nhom",
        "giay_bao_sach_vo",
        "thung_bia_carton",
        "chai_lo_thuy_tinh",
        "do_hop_kim_loai",
        "vo_trung",
        "khau_trang_y_te",
        "manh_gom_su_thuy_tinh_vo",
        "pin_da_qua_su_dung",
    }
)
COMMITTED_DROP_LIST = REPO_ROOT / "ml" / "src" / "data" / "hf_drop_list.csv"


class TestHfDropList(unittest.TestCase):
    def setUp(self) -> None:
        self.labels = bootstrap_dataset.load_canonical_labels()
        self._tmp = tempfile.TemporaryDirectory()
        self.tmp_path = Path(self._tmp.name)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def _write_drop_list(self, text: str) -> Path:
        path = self.tmp_path / "hf_drop_list.csv"
        path.write_text(text, encoding="utf-8")
        return path

    def _assert_load_fails(self, text: str, expected_fragment: str) -> None:
        path = self._write_drop_list(text)
        with self.assertRaises(ValueError) as ctx:
            bootstrap_dataset.load_hf_drop_list(path, self.labels)
        self.assertIn(expected_fragment, str(ctx.exception))

    def test_load_valid_drop_list_groups_by_item_id(self) -> None:
        path = self._write_drop_list(
            "﻿item_id,filename,reason\n"
            "chai_nhua_pet,hf_192_a1.jpg,stock_cutout\n"
            "\n"
            "chai_nhua_pet,hf_192_a2.jpg,watermark\n"
            "vo_trung,hf_12_b1.jpg,wrong_label\n"
            "vo_trung,hf_12_b2.jpg,illustration\n"
        )
        drops = bootstrap_dataset.load_hf_drop_list(path, self.labels)
        self.assertEqual(
            drops,
            {
                "chai_nhua_pet": {"hf_192_a1.jpg", "hf_192_a2.jpg"},
                "vo_trung": {"hf_12_b1.jpg", "hf_12_b2.jpg"},
            },
        )

    def test_header_only_drop_list_is_empty(self) -> None:
        path = self._write_drop_list("item_id,filename,reason\n")
        self.assertEqual(bootstrap_dataset.load_hf_drop_list(path, self.labels), {})

    def test_wrong_header_raises(self) -> None:
        self._assert_load_fails("item,filename,reason\n", "header must be")

    def test_unknown_reason_raises(self) -> None:
        self._assert_load_fails(
            "item_id,filename,reason\nchai_nhua_pet,hf_192_a1.jpg,cartoon\n",
            "unknown reason 'cartoon'",
        )

    def test_unknown_item_id_raises(self) -> None:
        self._assert_load_fails(
            "item_id,filename,reason\nchai_nhua,hf_192_a1.jpg,blurry\n",
            "unknown item_id 'chai_nhua'",
        )

    def test_malformed_filename_raises(self) -> None:
        self._assert_load_fails(
            "item_id,filename,reason\nchai_nhua_pet,a1.png,blurry\n",
            "must look like hf_<folder>_<stem>.jpg",
        )

    def test_wrong_column_count_raises(self) -> None:
        self._assert_load_fails(
            "item_id,filename,reason\nchai_nhua_pet,hf_192_a1.jpg\n",
            "expected 3 columns",
        )

    def test_duplicate_row_raises_with_line_number(self) -> None:
        self._assert_load_fails(
            "item_id,filename,reason\n"
            "chai_nhua_pet,hf_192_a1.jpg,blurry\n"
            "chai_nhua_pet,hf_192_a1.jpg,duplicate\n",
            ":3: duplicate row",
        )

    def test_hf_cache_filename_matches_raw_layout(self) -> None:
        self.assertEqual(
            bootstrap_dataset.hf_cache_filename("192", "train/192/eae082a38c6d_1444.jpg"),
            "hf_192_eae082a38c6d_1444.jpg",
        )

    def test_filter_preserves_order_and_backfills(self) -> None:
        candidates = [("192", f"train/192/img_{i}.jpg") for i in range(10)]
        drops = {"chai_nhua_pet": {"hf_192_img_1.jpg", "hf_192_img_3.jpg"}}

        kept = bootstrap_dataset.filter_hf_candidates("chai_nhua_pet", candidates, drops)
        selected = kept[:5]

        self.assertEqual(
            [rel for _, rel in selected],
            [f"train/192/img_{i}.jpg" for i in (0, 2, 4, 5, 6)],
        )
        # img_5 and img_6 backfill the two freed slots of the original top-5.
        self.assertEqual(len(kept), 8)

    def test_filter_ignores_drops_of_other_classes(self) -> None:
        candidates = [("12", f"train/12/egg_{i}.jpg") for i in range(4)]
        drops = {"chai_nhua_pet": {"hf_12_egg_0.jpg"}}
        kept = bootstrap_dataset.filter_hf_candidates("vo_trung", candidates, drops)
        self.assertEqual(kept, candidates)

    def test_build_dataset_drop_list_backfills_without_reshuffling(self) -> None:
        """Offline E2E: fake HF index + fake download, compare runs with and without the drop list."""
        fake_index = {
            folder_id: [f"train/{folder_id}/img_{i:04d}.jpg" for i in range(300)]
            for folders in bootstrap_dataset.ITEM_TO_HF_FOLDERS.values()
            for folder_id in folders
        }

        def run(drop_list: Path | None) -> tuple[dict[str, list[str]], str]:
            seen: dict[str, list[str]] = {}

            def fake_download(task: bootstrap_dataset.DownloadTask) -> bootstrap_dataset.SampleRecord:
                seen.setdefault(task.item_id, []).append(task.dest_path.name)
                return bootstrap_dataset.SampleRecord(
                    filepath=str(task.dest_path),
                    class_index=task.class_index,
                    item_id=task.item_id,
                    object_id=f"hf_{task.dest_path.stem}",
                    session_id=f"hf_{task.folder_id}",
                    source="hf_fritz1024",
                )

            log = io.StringIO()
            with (
                mock.patch.object(bootstrap_dataset, "fetch_hf_folder_index", return_value=fake_index),
                mock.patch.object(bootstrap_dataset, "download_and_validate_image", side_effect=fake_download),
                contextlib.redirect_stdout(log),
            ):
                bootstrap_dataset.build_dataset(
                    workers=1,
                    local_vn_dir=self.tmp_path / "no_local_vn",
                    manifest_path=self.tmp_path / "manifest.csv",
                    hf_drop_list=drop_list,
                )
            return seen, log.getvalue()

        baseline, _ = run(None)
        original = baseline["chai_nhua_pet"]
        dropped = original[:3]
        drop_list = self._write_drop_list(
            "item_id,filename,reason\n"
            + "".join(f"chai_nhua_pet,{name},stock_cutout\n" for name in dropped)
            + "chai_nhua_pet,hf_192_not_in_index.jpg,blurry\n"
        )
        cleaned, log = run(drop_list)

        selected = cleaned["chai_nhua_pet"]
        self.assertEqual(len(selected), bootstrap_dataset.MAX_PER_CLASS + 15)
        self.assertFalse(set(dropped) & set(selected))
        # Reviewed survivors keep their seeded order; exactly 3 new images are backfilled at the tail.
        self.assertEqual(selected[: len(original) - 3], original[3:])
        self.assertEqual(len(set(selected) - set(original)), 3)
        # The shared rng state is untouched, so every other class selects the same images.
        for item_id in self.labels:
            if item_id != "chai_nhua_pet":
                self.assertEqual(cleaned[item_id], baseline[item_id], item_id)
        self.assertIn("dropped 3 HF candidate(s)", log)
        self.assertIn("1 drop-list filename(s) match no HF candidate", log)

    @unittest.skipUnless(COMMITTED_DROP_LIST.is_file(), "hf_drop_list.csv not committed yet")
    def test_committed_drop_list_is_valid(self) -> None:
        drops = bootstrap_dataset.load_hf_drop_list(COMMITTED_DROP_LIST, self.labels)
        self.assertLessEqual(set(drops), HF_CLEANED_CLASSES)
        for item_id, filenames in drops.items():
            folders = set(bootstrap_dataset.ITEM_TO_HF_FOLDERS[item_id])
            for name in filenames:
                folder_id = name.split("_", 2)[1]
                self.assertIn(folder_id, folders, f"{item_id}/{name} is not from its HF folder(s)")



COMMITTED_RELABEL_LIST = REPO_ROOT / "ml" / "src" / "data" / "hf_relabel_list.csv"


class TestHfRelabelList(unittest.TestCase):
    def setUp(self) -> None:
        self.labels = bootstrap_dataset.load_canonical_labels()
        self._tmp = tempfile.TemporaryDirectory()
        self.tmp_path = Path(self._tmp.name)

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def _write(self, text: str, name: str = "hf_relabel_list.csv") -> Path:
        path = self.tmp_path / name
        path.write_text(text, encoding="utf-8")
        return path

    def test_load_valid_relabel_list_keeps_file_order(self) -> None:
        path = self._write(
            "from_item_id,filename,to_item_id\n"
            "lon_nhom,hf_117_b.jpg,do_hop_kim_loai\n"
            "\n"
            "lon_nhom,hf_117_a.jpg,do_hop_kim_loai\n"
        )
        rows = bootstrap_dataset.load_hf_relabel_list(path, self.labels)
        self.assertEqual(
            rows,
            [
                ("lon_nhom", "hf_117_b.jpg", "do_hop_kim_loai"),
                ("lon_nhom", "hf_117_a.jpg", "do_hop_kim_loai"),
            ],
        )

    def test_invalid_relabel_rows_raise(self) -> None:
        bad_bodies = {
            "header": "item_id,filename,reason\nlon_nhom,hf_117_a.jpg,do_hop_kim_loai\n",
            "unknown_target": "from_item_id,filename,to_item_id\nlon_nhom,hf_117_a.jpg,sat_thep\n",
            "same_class": "from_item_id,filename,to_item_id\nlon_nhom,hf_117_a.jpg,lon_nhom\n",
            "wrong_folder": "from_item_id,filename,to_item_id\nlon_nhom,hf_140_a.jpg,do_hop_kim_loai\n",
            "bad_name": "from_item_id,filename,to_item_id\nlon_nhom,a.jpg,do_hop_kim_loai\n",
            "listed_twice": (
                "from_item_id,filename,to_item_id\n"
                "lon_nhom,hf_117_a.jpg,do_hop_kim_loai\n"
                "lon_nhom,hf_117_a.jpg,manh_gom_su_thuy_tinh_vo\n"
            ),
        }
        for case, body in bad_bodies.items():
            with self.subTest(case=case), self.assertRaises(ValueError):
                bootstrap_dataset.load_hf_relabel_list(self._write(body, f"{case}.csv"), self.labels)

    def test_relabeled_candidates_follow_list_order_and_skip_unknown(self) -> None:
        by_folder = {"117": [f"train/117/can_{i}.jpg" for i in range(5)]}
        relabels = [
            ("lon_nhom", "hf_117_can_3.jpg", "do_hop_kim_loai"),
            ("lon_nhom", "hf_117_missing.jpg", "do_hop_kim_loai"),
            ("lon_nhom", "hf_117_can_1.jpg", "do_hop_kim_loai"),
        ]
        self.assertEqual(
            bootstrap_dataset.relabeled_hf_candidates("do_hop_kim_loai", relabels, by_folder),
            [("117", "train/117/can_3.jpg"), ("117", "train/117/can_1.jpg")],
        )
        self.assertEqual(bootstrap_dataset.relabeled_hf_candidates("lon_nhom", relabels, by_folder), [])

    def test_build_dataset_relabel_moves_images_without_reshuffling(self) -> None:
        """Offline E2E: relabeled cans leave lon_nhom and are appended to a short do_hop_kim_loai."""
        fake_index = {
            folder_id: [f"train/{folder_id}/img_{i:04d}.jpg" for i in range(300)]
            for folders in bootstrap_dataset.ITEM_TO_HF_FOLDERS.values()
            for folder_id in folders
        }
        for folder_id in bootstrap_dataset.ITEM_TO_HF_FOLDERS["do_hop_kim_loai"]:
            fake_index[folder_id] = fake_index[folder_id][:30]

        def run(relabel_list: Path | None) -> dict[str, list[str]]:
            seen: dict[str, list[str]] = {}

            def fake_download(task: bootstrap_dataset.DownloadTask) -> bootstrap_dataset.SampleRecord:
                seen.setdefault(task.item_id, []).append(task.dest_path.name)
                return bootstrap_dataset.SampleRecord(
                    filepath=str(task.dest_path),
                    class_index=task.class_index,
                    item_id=task.item_id,
                    object_id=f"hf_{task.dest_path.stem}",
                    session_id=f"hf_{task.folder_id}",
                    source="hf_fritz1024",
                )

            with (
                mock.patch.object(bootstrap_dataset, "fetch_hf_folder_index", return_value=fake_index),
                mock.patch.object(bootstrap_dataset, "download_and_validate_image", side_effect=fake_download),
                contextlib.redirect_stdout(io.StringIO()),
            ):
                bootstrap_dataset.build_dataset(
                    workers=1,
                    local_vn_dir=self.tmp_path / "no_local_vn",
                    manifest_path=self.tmp_path / "manifest.csv",
                    hf_relabel_list=relabel_list,
                )
            return seen

        baseline = run(None)
        moved = baseline["lon_nhom"][:3]
        relabeled = run(
            self._write(
                "from_item_id,filename,to_item_id\n"
                + "".join(f"lon_nhom,{name},do_hop_kim_loai\n" for name in moved)
            )
        )

        self.assertFalse(set(moved) & set(relabeled["lon_nhom"]))
        self.assertEqual(relabeled["lon_nhom"][: len(baseline["lon_nhom"]) - 3], baseline["lon_nhom"][3:])
        # Own candidates first in seeded order, then the relabeled ones in list order.
        self.assertEqual(relabeled["do_hop_kim_loai"], baseline["do_hop_kim_loai"] + moved)
        for item_id in self.labels:
            if item_id not in ("lon_nhom", "do_hop_kim_loai"):
                self.assertEqual(relabeled[item_id], baseline[item_id], item_id)

    @unittest.skipUnless(COMMITTED_RELABEL_LIST.is_file(), "hf_relabel_list.csv not committed yet")
    def test_committed_relabel_list_is_valid(self) -> None:
        rows = bootstrap_dataset.load_hf_relabel_list(COMMITTED_RELABEL_LIST, self.labels)
        drops = (
            bootstrap_dataset.load_hf_drop_list(COMMITTED_DROP_LIST, self.labels)
            if COMMITTED_DROP_LIST.is_file()
            else {}
        )
        for _, filename, to_item in rows:
            self.assertNotIn(filename, drops.get(to_item, set()), f"{filename} is dropped in {to_item}")


if __name__ == "__main__":
    unittest.main(verbosity=2)
