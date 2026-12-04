"""Parallel-run check: proves the Python replacement gives exactly the same exceptions as the legacy VBA macro.

Usage: python parity.py <vba_output.csv> <python_output.csv> <report.md>
"""
import csv
import sys


def load_pairs(path):
    with open(path, newline="", encoding="utf-8-sig") as fh:
        return {(r["trade_id"].strip(), r["exception"].strip()) for r in csv.DictReader(fh)}


def compare(vba_csv, py_csv):
    vba, py = load_pairs(vba_csv), load_pairs(py_csv)
    return vba, py, sorted(vba - py), sorted(py - vba)


def main(argv):
    if len(argv) != 4:
        print(__doc__)
        return 2
    vba, py, only_vba, only_py = compare(argv[1], argv[2])
    ok = not only_vba and not only_py
    lines = ["# Parallel Run: VBA macro vs Python replacement", "",
             f"- Exceptions found by the VBA macro: **{len(vba)}**",
             f"- Exceptions found by the Python replacement: **{len(py)}**",
             f"- Result: **{'MATCH - safe to retire the macro' if ok else 'MISMATCH - do not cut over'}**", ""]
    if not ok:
        lines += ["| Only in VBA | Only in Python |", "|---|---|"]
        for i in range(max(len(only_vba), len(only_py))):
            a = " / ".join(only_vba[i]) if i < len(only_vba) else ""
            b = " / ".join(only_py[i]) if i < len(only_py) else ""
            lines.append(f"| {a} | {b} |")
    with open(argv[3], "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    print("parity:", "MATCH" if ok else "MISMATCH", f"({len(vba)} vs {len(py)})")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
