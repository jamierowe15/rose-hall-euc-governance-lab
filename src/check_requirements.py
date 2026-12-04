"""Requirements checklist: maps each requirement of the role to the evidence this lab produced.
PASS = evidence exists and checks out; MANUAL = a step you finish yourself (guide in the folder); FAIL = fix and rerun.
Writes CHECKLIST.md and prints the result. Exit code 1 if anything FAILs.
"""
import csv
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def p(*parts):
    return os.path.join(ROOT, *parts)


def exists(*parts):
    return os.path.exists(p(*parts))


def has_text(path, *needles):
    if not os.path.exists(path):
        return False
    text = open(path, encoding="utf-8", errors="ignore").read()
    return all(n in text for n in needles)


def any_file(pattern):
    return bool(glob.glob(p(pattern)))


def status():
    path = p("reports", "run_status.json")
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def no_full_accounts():
    """Data privacy: no 9-digit account number appears in any generated report."""
    trades = p("data", "trades.csv")
    if not os.path.exists(trades):
        return False
    with open(trades, newline="", encoding="utf-8") as fh:
        accounts = {r["account"] for r in csv.DictReader(fh)}
    for f in glob.glob(p("reports", "*.*")):
        if f.endswith((".csv", ".md", ".json")):
            text = open(f, encoding="utf-8", errors="ignore").read()
            if any(a in text for a in accounts):
                return False
    return True


def demo_link():
    path = p("docs", "demo-link.txt")
    return os.path.exists(path) and re.search(r"https?://", open(path, encoding="utf-8").read()) is not None


def checks():
    st = status()
    vba = st.get("vba_ran")
    rows = [
        ("R01", "Gather business requirements", "docs/requirements.md",
         "PASS" if has_text(p("docs", "requirements.md"), "Acceptance criteria", "BR-") else "FAIL"),
        ("R02", "Assess impact of proposed changes", "docs/change-impact-assessment.md",
         "PASS" if has_text(p("docs", "change-impact-assessment.md"), "Rollback") else "FAIL"),
        ("R03", "Identify automation opportunities", "reports/automation_opportunities.md",
         "PASS" if has_text(p("reports", "automation_opportunities.md"), "hours a year") else "FAIL"),
        ("R04", "Python automation", "src/euc_review.py, src/trade_exceptions.py",
         "PASS" if exists("reports", "euc_gap_report.csv") and exists("reports", "trade_exceptions_python.csv") else "FAIL"),
        ("R05", "Testing of automation (unit tests)", "tests/ (python -m unittest)",
         "PASS" if st.get("tests_passed") else "FAIL"),
        ("R06", "VBA (legacy macro run in Excel)", "vba/TradeExceptions.bas, excel/*.xlsm",
         "PASS" if vba else "MANUAL"),
        ("R07", "Change + implementation: VBA retired with parallel-run proof", "reports/parity_report.md",
         ("PASS" if has_text(p("reports", "parity_report.md"), "MATCH - safe") else "FAIL") if vba else "MANUAL"),
        ("R08", "PySpark notebook for Databricks", "databricks/trade_exceptions_databricks.py",
         "PASS" if has_text(p("databricks", "trade_exceptions_databricks.py"), "pyspark") else "FAIL"),
        ("R09", "Databricks run (screenshot in databricks/)", "databricks/RUN-GUIDE.md",
         "PASS" if any_file("databricks/*.png") else "MANUAL"),
        ("R10", "Power BI dataset prepared (star schema + DAX)", "powerbi/data, powerbi/measures.dax",
         "PASS" if exists("powerbi", "data", "fact_gaps.csv") and exists("powerbi", "measures.dax") else "FAIL"),
        ("R11", "Power BI dashboard (.pbix in powerbi/)", "powerbi/BUILD-GUIDE.md",
         "PASS" if any_file("powerbi/*.pbix") else "MANUAL"),
        ("R12", "Power Apps data source (Excel table)", "powerapps/EUC_Register.xlsx",
         "PASS" if exists("powerapps", "EUC_Register.xlsx") else "FAIL"),
        ("R13", "Power Apps intake app (screenshot in powerapps/)", "powerapps/BUILD-GUIDE.md",
         "PASS" if any_file("powerapps/*.png") else "MANUAL"),
        ("R14", "Process flows (current and future state)", "docs/process-flows.md",
         "PASS" if has_text(p("docs", "process-flows.md"), "flowchart", "Future state") else "FAIL"),
        ("R15", "Maintain EUC inventory", "powerapps/EUC_Register.xlsx, reports/EUC_Governance_Review.xlsx",
         "PASS" if exists("reports", "EUC_Governance_Review.xlsx") else "FAIL"),
        ("R16", "Review tools against governance requirements, identify gaps", "reports/euc_gap_report.csv",
         "PASS" if exists("reports", "euc_gap_report.csv") and exists("config", "governance_rules.json") else "FAIL"),
        ("R17", "Help implement improvements (remediation plan)", "reports/remediation_plan.md",
         "PASS" if has_text(p("reports", "remediation_plan.md"), "agreed fixes") else "FAIL"),
        ("R18", "Protect confidential information (no account numbers in outputs)", "reports/*",
         "PASS" if no_full_accounts() else "FAIL"),
        ("R19", "Investigate issues and escalate", "reports/escalations.md",
         "PASS" if has_text(p("reports", "escalations.md"), "escalate_to") else "FAIL"),
        ("R20", "Communicate to Governance, Compliance, Audit (presentation)", "docs/presentation/EUC_Governance_Review.pptx",
         "PASS" if exists("docs", "presentation", "EUC_Governance_Review.pptx") else "FAIL"),
        ("R21", "Share knowledge / cross-training guide", "docs/euc-registration-guide.md",
         "PASS" if has_text(p("docs", "euc-registration-guide.md"), "Step") else "FAIL"),
        ("R22", "Recorded demo (link in docs/demo-link.txt)", "docs/DEMO-SCRIPT.md",
         "PASS" if demo_link() else "MANUAL"),
        ("R23", "Version control (Git commit)", ".git",
         "PASS" if st.get("git_commit") else "FAIL"),
    ]
    return rows


def main():
    rows = checks()
    counts = {k: sum(1 for r in rows if r[3] == k) for k in ("PASS", "MANUAL", "FAIL")}
    md = ["# Requirements Checklist", "",
          "| # | Requirement | Evidence | Result |", "|---|---|---|---|"]
    md += [f"| {i} | {req} | `{ev}` | {res} |" for i, req, ev, res in rows]
    md += ["", f"**PASS {counts['PASS']}  |  MANUAL {counts['MANUAL']}  |  FAIL {counts['FAIL']}**", "",
           "MANUAL items need a sign-in (Databricks, Power BI, Power Apps) or a recording. "
           "Follow the guide in each folder, then run the lab again to turn them into PASS."]
    with open(p("CHECKLIST.md"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(md) + "\n")
    for i, req, ev, res in rows:
        print(f"[{res:<6}] {i} {req}")
    print(f"PASS {counts['PASS']}  MANUAL {counts['MANUAL']}  FAIL {counts['FAIL']}")
    return 1 if counts["FAIL"] else 0


if __name__ == "__main__":
    sys.exit(main())
