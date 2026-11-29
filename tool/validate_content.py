#!/usr/bin/env python3
"""Validator konten Math Adventure.

Mengecek setiap template soal di assets/content terhadap aturan kurikulum
(angka 1-10, pilihan jawaban cukup, penjumlahan tidak lewat 10, dan seterusnya)
lalu menghitung perkiraan jumlah variasi soal per level.

Jalankan dari akar proyek:  python3 tool/validate_content.py
Keluar dengan kode 1 bila ada kesalahan.
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "content"
KNOWN_OBJECTS = {"apple", "orange", "banana", "strawberry", "grapes", "flower", "tree", "mushroom"}
KNOWN_SHAPES = {"circle", "triangle", "square", "rectangle", "star"}
KIND_INTERACTION = {
    "count_choice": "choice", "numeral_to_group": "choice", "match_numbers": "match",
    "tap_n": "tapSelect", "drag_n": "dragDrop", "missing_number": "choice",
    "neighbor_number": "choice", "order_numbers": "order", "compare_groups": "choice",
    "add_choice": "choice", "sub_choice": "choice", "shape_choice": "choice",
    "shape_tap": "tapSelect", "pattern_next": "choice", "size_order": "order",
}
KIND_VARS = {
    "count_choice": {"n", "obj"}, "numeral_to_group": {"n", "obj"}, "match_numbers": {"obj"},
    "tap_n": {"n", "obj"}, "drag_n": {"n", "obj"}, "missing_number": set(),
    "neighbor_number": {"n", "mode"}, "order_numbers": set(), "compare_groups": {"ask", "obj"},
    "add_choice": {"a", "b", "obj"}, "sub_choice": {"a", "b", "obj"}, "shape_choice": {"shape"},
    "shape_tap": {"shape", "color"}, "pattern_next": set(), "size_order": {"shape"},
}
LEVEL_TOPIC = {1: "number_recognition", 2: "counting", 3: "sequence", 4: "comparison",
               5: "addition", 6: "subtraction", 7: "shapes", 8: "patterns"}

errors: list[str] = []


def err(where: str, msg: str) -> None:
    errors.append(f"{where}: {msg}")


def placeholders(s: str) -> set[str]:
    return set(re.findall(r"\{(\w+)\}", s))


def variations(kind: str, p: dict) -> int:
    """Perkiraan jumlah soal berbeda (tanpa menghitung acakan posisi pilihan)."""
    objs = len(p.get("objects", ["apple", "orange", "strawberry"]))
    if kind in ("count_choice", "numeral_to_group"):
        return (p["max"] - p["min"] + 1) * objs
    if kind == "match_numbers":
        from math import comb, factorial
        n = p["max"] - p["min"] + 1
        return comb(n, p["pairs"]) * factorial(p["pairs"]) * objs
    if kind in ("tap_n", "drag_n"):
        return (p["max"] - p["min"] + 1) * (p.get("extraMax", 3) - p.get("extraMin", 1) + 1) * objs
    if kind == "missing_number":
        starts = min(p.get("startMax", 1), p.get("max", 10) - p["length"] + 1) - p.get("startMin", 1) + 1
        holes = min(p.get("holeMax", p["length"] - 1), p["length"] - 1) - p.get("holeMin", 1) + 1
        return starts * holes
    if kind == "neighbor_number":
        return (p["max"] - p["min"] + 1) * len(p["modes"])
    if kind == "order_numbers":
        from math import comb
        return comb(p["max"] - p["min"] + 1, p["count"])
    if kind == "compare_groups":
        from math import comb
        return comb(p["max"] - p["min"] + 1, p["groups"]) * len(p["ask"]) * objs
    if kind == "add_choice":
        total = 0
        for a in range(p["aMin"], p["aMax"] + 1):
            for b in range(p["bMin"], min(p["bMax"], p["sumMax"] - a) + 1):
                total += 1
        return total * objs
    if kind == "sub_choice":
        total = 0
        for a in range(p["aMin"], p["aMax"] + 1):
            for b in range(p["bMin"], min(p["bMax"], a) + 1):
                total += 1
        return total * objs
    if kind == "shape_choice":
        return len(p["kinds"]) * 5
    if kind == "shape_tap":
        return len(p["kinds"]) * (p["targetMax"] - p["targetMin"] + 1) * (5 if p.get("colorMatch") else 1)
    if kind == "pattern_next":
        from math import perm
        return perm(5, p["unit"]) * (perm(5, p["unit"]) if p.get("mode") == "both" else 5)
    if kind == "size_order":
        return len(p["kinds"]) * 5
    return 0


def check_template(level: int, t: dict) -> int:
    where = f"level {level} / {t.get('id')}"
    for key in ("id", "topic", "kind", "interaction", "instruction", "hint", "params"):
        if key not in t:
            err(where, f"kolom '{key}' tidak ada")
            return 0
    kind = t["kind"]
    if kind not in KIND_INTERACTION:
        err(where, f"jenis '{kind}' tidak dikenal")
        return 0
    if t["interaction"] != KIND_INTERACTION[kind]:
        err(where, f"interaksi '{t['interaction']}' tidak cocok untuk {kind}")
    if level in LEVEL_TOPIC and t["topic"] != LEVEL_TOPIC[level]:
        err(where, f"topik '{t['topic']}' tidak sesuai level {level}")
    if set(t["params"]) - {"easy", "medium", "advanced"}:
        err(where, "difficulty harus easy, medium, atau advanced")
    if "easy" not in t["params"]:
        err(where, "setiap template wajib punya difficulty easy (dipakai soal remedial)")

    count = 0
    for d, p in t["params"].items():
        w = f"{where} [{d}]"
        text = p.get("instruction", t["instruction"])
        unknown = placeholders(text) - KIND_VARS[kind]
        if unknown:
            err(w, f"placeholder tidak dikenal di instruksi: {unknown}")
        unknown_h = placeholders(p.get("hint", t["hint"])) - KIND_VARS[kind]
        if unknown_h:
            err(w, f"placeholder tidak dikenal di hint: {unknown_h}")
        for o in p.get("objects", []):
            if o not in KNOWN_OBJECTS:
                err(w, f"benda '{o}' tidak punya gambar")
        for k in p.get("kinds", []):
            if k not in KNOWN_SHAPES:
                err(w, f"bentuk '{k}' tidak dikenal")
        for key in ("min", "max", "aMax", "bMax", "sumMax"):
            if key in p and not (0 <= p[key] <= 10):
                err(w, f"{key}={p[key]} di luar rentang 0-10")
        if "min" in p and "max" in p and p["min"] > p["max"]:
            err(w, "min lebih besar dari max")
        opts = p.get("options", 3)
        if not 2 <= opts <= 4:
            err(w, f"jumlah pilihan {opts}; untuk anak 5-6 tahun pakai 2-4")

        if kind == "add_choice":
            if p["aMin"] + p["bMin"] > p["sumMax"]:
                err(w, "aMin + bMin melebihi sumMax, soal tidak bisa dibuat")
            if p["sumMax"] > 10:
                err(w, "penjumlahan melewati 10")
        if kind == "sub_choice" and p["bMin"] > p["aMax"]:
            err(w, "bMin lebih besar dari aMax")
        if kind == "missing_number":
            if p.get("max", 10) - p["length"] + 1 < p.get("startMin", 1):
                err(w, "deret tidak muat di bawah angka maksimum")
        if kind == "compare_groups":
            span = p["max"] - p["min"]
            if span < p.get("minDiff", 1) * (p["groups"] - 1):
                err(w, "rentang terlalu sempit untuk selisih minimum")
        if kind in ("tap_n", "drag_n") and p["max"] + p.get("extraMax", 3) > 12:
            err(w, "terlalu banyak benda di layar (lebih dari 12)")
        if kind == "match_numbers" and p["max"] - p["min"] + 1 < p["pairs"]:
            err(w, "angka tidak cukup untuk jumlah pasangan")
        if kind == "order_numbers" and p["max"] - p["min"] + 1 < p["count"]:
            err(w, "angka tidak cukup untuk diurutkan")
        if kind == "shape_tap":
            need = p["targetMax"] + (2 if p.get("colorMatch") else 0) + 1
            if p["total"] < need:
                err(w, f"total {p['total']} terlalu sedikit, minimal {need}")
            if len(p["kinds"]) < 2:
                err(w, "butuh minimal 2 bentuk")
        if kind == "pattern_next" and not 2 <= p["unit"] <= 4:
            err(w, "unit pola harus 2-4 (AB sampai ABCD)")
        count += variations(kind, p)
    return count


def main() -> int:
    levels = json.loads((ROOT / "levels.json").read_text(encoding="utf-8"))
    ids = [lv["id"] for lv in levels]
    if ids != list(range(1, 11)):
        err("levels.json", f"harus berisi level 1-10 berurutan, ditemukan {ids}")
    seen = set()
    report = []
    for lv in levels:
        f = ROOT / f"level_{lv['id']:02d}.json"
        if not f.exists():
            err(f.name, "file tidak ada")
            continue
        data = json.loads(f.read_text(encoding="utf-8"))
        templates = data["templates"]
        if not lv.get("mixed") and not templates:
            err(f.name, "level non-campuran butuh minimal satu template")
        total = 0
        for t in templates:
            if t["id"] in seen:
                err(f.name, f"id template ganda: {t['id']}")
            seen.add(t["id"])
            total += check_template(lv["id"], t)
        kinds = sorted({t["interaction"] for t in templates})
        report.append((lv["id"], lv["world"], len(templates), total, kinds, lv.get("mixed", False)))

    all_inter = set()
    for lv_id in range(1, 9):
        data = json.loads((ROOT / f"level_{lv_id:02d}.json").read_text(encoding="utf-8"))
        all_inter |= {t["interaction"] for t in data["templates"]}
    if len(all_inter) < 3:
        err("konten", "MVP mewajibkan minimal 3 tipe interaksi")

    print(f"{'Lv':>2}  {'Dunia':<20} {'Tpl':>3}  {'Variasi':>7}  Interaksi")
    grand = 0
    for lv_id, world, n, total, kinds, mixed in report:
        if mixed:
            print(f"{lv_id:>2}  {world:<20} {'-':>3}  {'campur':>7}  menarik soal dari level 1-8")
        else:
            grand += total
            print(f"{lv_id:>2}  {world:<20} {n:>3}  {total:>7}  {', '.join(kinds)}")
    print(f"\nTotal variasi soal level 1-8: {grand}")
    print(f"Tipe interaksi dipakai: {', '.join(sorted(all_inter))} ({len(all_inter)})")
    if errors:
        print(f"\n{len(errors)} masalah ditemukan:")
        for e in errors:
            print("  -", e)
        return 1
    print("\nSemua template lolos validasi.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
