"""Builds the Office artifacts from the review results:
- powerapps/EUC_Register.xlsx  (Excel table 'EUCRegister' that Power Apps can build an app from)
- reports/EUC_Governance_Review.xlsx (inventory, risk register, gaps)
- docs/presentation/EUC_Governance_Review.pptx (findings deck for Governance, Compliance and Audit partners)
"""
import csv
import json
import os
import sys

from openpyxl import Workbook
from openpyxl.formatting.rule import CellIsRule
from openpyxl.styles import Font, PatternFill
from openpyxl.worksheet.datavalidation import DataValidation
from openpyxl.worksheet.table import Table, TableStyleInfo
from pptx import Presentation
from pptx.chart.data import CategoryChartData
from pptx.dml.color import RGBColor
from pptx.enum.chart import XL_CHART_TYPE, XL_LEGEND_POSITION
from pptx.util import Inches, Pt

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NAVY = RGBColor(0x1F, 0x38, 0x64)
GREY = RGBColor(0x40, 0x40, 0x40)


def read_csv(path):
    with open(path, newline="", encoding="utf-8-sig") as fh:
        return list(csv.DictReader(fh))


def add_sheet(wb, title, rows, table_name, first=False):
    ws = wb.active if first else wb.create_sheet()
    ws.title = title
    headers = list(rows[0].keys())
    ws.append(headers)
    for r in rows:
        ws.append([int(v) if isinstance(v, str) and v.isdigit() else v for v in r.values()])
    ref = f"A1:{ws.cell(row=1, column=len(headers)).column_letter}{len(rows) + 1}"
    t = Table(displayName=table_name, ref=ref)
    t.tableStyleInfo = TableStyleInfo(name="TableStyleMedium2", showRowStripes=True)
    ws.add_table(t)
    for i, h in enumerate(headers, start=1):
        ws.column_dimensions[ws.cell(row=1, column=i).column_letter].width = max(12, min(45, len(h) + 4))
    ws.freeze_panes = "A2"
    return ws, headers


def build_register(inventory):
    path = os.path.join(ROOT, "powerapps", "EUC_Register.xlsx")
    if os.path.exists(path):  # never overwrite: Power Apps edits this file
        return path
    wb = Workbook()
    ws, headers = add_sheet(wb, "EUCRegister", inventory, "EUCRegister", first=True)
    n = len(inventory) + 200
    for col, options in (("type", "VBA Macro,Excel Workbook,Access Database,Python Script,Word Macro,Power BI Report"),
                         ("criticality", "High,Medium,Low")):
        letter = ws.cell(row=1, column=headers.index(col) + 1).column_letter
        dv = DataValidation(type="list", formula1=f'"{options}"', allow_blank=False)
        ws.add_data_validation(dv)
        dv.add(f"{letter}2:{letter}{n}")
    for col in ("client_data", "version_control", "access_restricted", "documented", "change_log"):
        letter = ws.cell(row=1, column=headers.index(col) + 1).column_letter
        dv = DataValidation(type="list", formula1='"Y,N"', allow_blank=False)
        ws.add_data_validation(dv)
        dv.add(f"{letter}2:{letter}{n}")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    wb.save(path)
    return path


def build_review_workbook(inventory, risk, gaps):
    wb = Workbook()
    add_sheet(wb, "Inventory", inventory, "Inventory", first=True)
    ws, headers = add_sheet(wb, "Risk Register", risk, "RiskRegister")
    letter = ws.cell(row=1, column=headers.index("risk_rating") + 1).column_letter
    rng = f"{letter}2:{letter}{len(risk) + 1}"
    for value, color in (('"High"', "F8CBAD"), ('"Medium"', "FFE699"), ('"Compliant"', "C6EFCE")):
        ws.conditional_formatting.add(rng, CellIsRule(operator="equal", formula=[value], fill=PatternFill("solid", fgColor=color)))
    add_sheet(wb, "Gaps", gaps, "Gaps")
    path = os.path.join(ROOT, "reports", "EUC_Governance_Review.xlsx")
    wb.save(path)
    return path


def _title(slide, text, sub=None):
    tb = slide.shapes.add_textbox(Inches(0.6), Inches(0.4), Inches(12), Inches(0.9))
    p = tb.text_frame.paragraphs[0]
    p.text = text
    p.font.size, p.font.bold, p.font.color.rgb = Pt(30), True, NAVY
    if sub:
        p2 = tb.text_frame.add_paragraph()
        p2.text = sub
        p2.font.size, p2.font.color.rgb = Pt(16), GREY


def _bullets(slide, items, top=1.6, left=0.6, width=12, size=20):
    tb = slide.shapes.add_textbox(Inches(left), Inches(top), Inches(width), Inches(5))
    tf = tb.text_frame
    tf.word_wrap = True
    for i, item in enumerate(items):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.text = "\u2022  " + item
        p.font.size = Pt(size)
        p.space_after = Pt(10)


def build_deck(summary, risk, esc, parity_text):
    prs = Presentation()
    prs.slide_width, prs.slide_height = Inches(13.333), Inches(7.5)
    blank = prs.slide_layouts[6]

    s = prs.slides.add_slide(blank)
    _title(s, "EUC Governance Review & Automation", f"Wealth Operations sample area  |  as of {summary['as_of']}")
    _bullets(s, [f"{summary['euc_count']} end-user computing tools reviewed against 8 governance rules",
                 f"{summary['gap_count']} control gaps found; {summary['compliant']} tools fully compliant",
                 f"{summary['escalations']} items escalated to Compliance / EUC Governance",
                 f"{summary['opportunity_hours']:,} manual hours a year identified for automation"], top=2.2)

    s = prs.slides.add_slide(blank)
    _title(s, "Where the gaps are", "Count of tools failing each rule")
    data = CategoryChartData()
    items = sorted(summary["gaps_by_rule"].items(), key=lambda kv: kv[1])
    data.categories = [k for k, _ in items]
    data.add_series("Tools with gap", [v for _, v in items])
    chart = s.shapes.add_chart(XL_CHART_TYPE.BAR_CLUSTERED, Inches(0.6), Inches(1.5), Inches(12), Inches(5.6), data).chart
    chart.has_legend = False
    chart.plots[0].has_data_labels = True
    chart.plots[0].series[0].format.fill.solid()
    chart.plots[0].series[0].format.fill.fore_color.rgb = NAVY

    s = prs.slides.add_slide(blank)
    _title(s, "Highest-risk tools", "Risk score = criticality weight x severity of open gaps")
    top = sorted(risk, key=lambda r: int(r["risk_score"]), reverse=True)[:6]
    rows, cols = len(top) + 1, 5
    tbl = s.shapes.add_table(rows, cols, Inches(0.6), Inches(1.6), Inches(12), Inches(0.5) * rows).table
    for c, h in enumerate(["EUC", "Tool", "Criticality", "Gaps", "Rating"]):
        tbl.cell(0, c).text = h
    for r, e in enumerate(top, start=1):
        for c, v in enumerate([e["euc_id"], e["name"], e["criticality"], e["gap_count"], e["risk_rating"]]):
            tbl.cell(r, c).text = str(v)
    for r in range(rows):
        for c in range(cols):
            for p in tbl.cell(r, c).text_frame.paragraphs:
                p.font.size = Pt(16)

    s = prs.slides.add_slide(blank)
    _title(s, "Escalations", "Issues that need approval outside the tool owner")
    _bullets(s, [f"{e['euc_id']} {e['name']}: {e['issue']} -> {e['escalate_to']}" for e in esc[:7]] or ["None"], size=17)

    s = prs.slides.add_slide(blank)
    _title(s, "Retiring a risky macro: EUC-001", "Daily Trade Exceptions Report (VBA) -> Python")
    _bullets(s, ["Rebuilt the macro's 5 exception rules in Python, stored in Git, covered by unit tests",
                 "Account numbers masked in every output",
                 "Parallel run against the original macro: " + parity_text,
                 "Same logic also runs as a PySpark notebook in Databricks for larger volumes",
                 "Change impact assessment and rollback plan documented before cut-over"])

    s = prs.slides.add_slide(blank)
    _title(s, "Recommended next steps")
    _bullets(s, ["Restrict access on tools holding client data (Compliance sign-off)",
                 "Assign owners and backups; owners complete annual attestation",
                 "Move high-hour Excel trackers to a Power Apps intake form + Power BI reporting",
                 "Track remediation in the Power BI EUC dashboard until all gaps close",
                 "Run this review monthly; new tools registered through the Power Apps form"])

    path = os.path.join(ROOT, "docs", "presentation", "EUC_Governance_Review.pptx")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    prs.save(path)
    return path


def main():
    inventory = read_csv(os.path.join(ROOT, "data", "euc_inventory.csv"))
    risk = read_csv(os.path.join(ROOT, "reports", "euc_risk_register.csv"))
    gaps = read_csv(os.path.join(ROOT, "reports", "euc_gap_report.csv"))
    esc = read_csv(os.path.join(ROOT, "reports", "escalations.csv"))
    with open(os.path.join(ROOT, "reports", "review_summary.json"), encoding="utf-8") as fh:
        summary = json.load(fh)
    parity_file = os.path.join(ROOT, "reports", "parity_report.md")
    parity_text = "pending (run the lab on a PC with Excel)"
    if os.path.exists(parity_file):
        parity_text = "MATCH, identical results" if "MATCH - safe" in open(parity_file, encoding="utf-8").read() else "MISMATCH, investigate"
    for p in (build_register(inventory), build_review_workbook(inventory, risk, gaps), build_deck(summary, risk, esc, parity_text)):
        print("built", os.path.relpath(p, ROOT))
    return 0


if __name__ == "__main__":
    sys.exit(main())
