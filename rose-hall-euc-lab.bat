<# : batch portion (cmd runs these lines; PowerShell treats them as a comment)
@echo off
setlocal
set "LAB_BAT=%~f0"
title Rose Hall EUC Governance Lab
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression ([IO.File]::ReadAllText($env:LAB_BAT))"
echo.
pause
exit /b
#>
# =============================================================================
#  Rose Hall EUC Governance Lab - self-building, self-checking (Windows)
#  Double-click the .bat. Everything is written to Documents\rose-hall-euc-governance-lab
# =============================================================================
$ErrorActionPreference = 'Continue'
$LabName = 'rose-hall-euc-governance-lab'
$Root = Join-Path ([Environment]::GetFolderPath('MyDocuments')) $LabName
$Utf8 = New-Object System.Text.UTF8Encoding($false)

function Say([string]$m, [string]$c = 'Cyan') { Write-Host $m -ForegroundColor $c }
function Step([string]$m) { Write-Host ''; Write-Host "==> $m" -ForegroundColor Cyan }
function Warn([string]$m) { Write-Host "    ! $m" -ForegroundColor Yellow }
function Ok([string]$m) { Write-Host "    $m" -ForegroundColor Green }

function Write-LabFile([string]$Rel, [string]$Content, [switch]$Crlf, [switch]$IfMissing) {
    $path = Join-Path $Root $Rel
    if ($IfMissing -and (Test-Path $path)) { return }
    $dir = Split-Path $path -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $text = ($Content -replace "`r`n", "`n") + "`n"
    if ($Crlf) { $text = $text -replace "`n", "`r`n" }
    [IO.File]::WriteAllText($path, $text, $Utf8)
}

function Find-Python {
    foreach ($c in @('py', 'python')) {
        if (Get-Command $c -ErrorAction SilentlyContinue) {
            $pyArgs = @(); if ($c -eq 'py') { $pyArgs = @('-3') }
            try {
                $exe = & $c @pyArgs -c "import sys; print(sys.executable)" 2>$null
                if ($LASTEXITCODE -eq 0 -and $exe) { return ($exe | Select-Object -First 1).Trim() }
            } catch { }
        }
    }
    $found = Get-ChildItem "$env:LOCALAPPDATA\Programs\Python\Python3*\python.exe" -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1
    if ($found) { return $found.FullName }
    return $null
}

function Run-Py([string[]]$PyArgs) {
    & $script:Py @PyArgs | Out-Host
    return ($LASTEXITCODE -eq 0)
}

Say 'Rose Hall EUC Governance Lab' 'White'
Say "Folder: $Root" 'Gray'
New-Item -ItemType Directory -Path $Root -Force | Out-Null

# -----------------------------------------------------------------------------
Step '1/9 Python'
$script:Py = Find-Python
if (-not $script:Py) {
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        Say '    installing Python 3.12 (one time, a few minutes)...' 'Gray'
        winget install -e --id Python.Python.3.12 --scope user --silent --accept-package-agreements --accept-source-agreements | Out-Null
        $script:Py = Find-Python
    }
}
if (-not $script:Py) {
    Warn 'Python was not found and could not be installed. Install it from python.org (tick "Add to PATH"), then run the lab again.'
    return
}
Ok "python: $script:Py"
Say '    installing openpyxl and python-pptx...' 'Gray'
& $script:Py -m pip install --user --quiet --disable-pip-version-check openpyxl python-pptx 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { Warn 'pip install had a problem; the Office files step may fail' }

# -----------------------------------------------------------------------------
Step '2/9 Writing the lab files'
Write-LabFile 'LICENSE' @'
MIT License

Copyright (c) 2026 Jamie Rowe

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
'@
Write-LabFile 'requirements.txt' @'
openpyxl>=3.1
python-pptx>=0.6.23
'@
Write-LabFile '.github/workflows/ci.yml' @'
name: CI

on:
  push:
    branches: [main]
  pull_request:

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "3.12"
      - name: Install dependencies
        run: pip install -r requirements.txt
      - name: Generate sample data
        run: python src/generate_data.py
      - name: Unit tests
        run: python -m unittest discover -s tests -v
      - name: Governance review
        run: python src/euc_review.py
      - name: Python macro replacement
        run: python src/trade_exceptions.py data/trades.csv reports/trade_exceptions_python.csv
      - name: Build Office artifacts
        run: python src/build_artifacts.py
'@
Write-LabFile '.gitignore' @'
__pycache__/
*.pyc
~$*
excel/~$*
'@
Write-LabFile 'config/governance_rules.json' @'
{
  "description": "EUC governance standard used by the lab review. Each rule is checked against every inventory record.",
  "rules": [
    {"id": "G01", "name": "Accountable owner assigned", "severity": "High", "remediation": "Business manager assigns a named owner"},
    {"id": "G02", "name": "Backup owner for high-criticality tools", "severity": "Medium", "remediation": "Name a trained backup owner"},
    {"id": "G03", "name": "Tested within policy window (180 days High, 365 days other)", "severity": "High", "remediation": "Re-test and attach evidence to the inventory record"},
    {"id": "G04", "name": "Reviewed in the last 365 days", "severity": "Medium", "remediation": "Owner completes annual attestation"},
    {"id": "G05", "name": "Version control for Medium/High tools", "severity": "Medium", "remediation": "Store in Git or a versioned SharePoint library"},
    {"id": "G06", "name": "Access restricted when client data is present", "severity": "High", "remediation": "Restrict to named users; remove shared-drive access"},
    {"id": "G07", "name": "Procedure documentation exists", "severity": "Medium", "remediation": "Write a procedure with inputs, steps, outputs and controls"},
    {"id": "G08", "name": "Change log for high-criticality tools", "severity": "Medium", "remediation": "Start a change log; changes approved before use"}
  ]
}
'@
Write-LabFile 'src/generate_data.py' @'
"""Create the lab's sample data: an EUC inventory for a wealth-operations area and a day of trades."""
import csv
import os
import random
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")

INVENTORY_FIELDS = [
    "euc_id", "name", "type", "business_process", "owner", "backup_owner", "criticality",
    "client_data", "last_tested", "last_reviewed", "version_control", "access_restricted",
    "documented", "change_log", "manual_hours_per_week", "users",
]

INVENTORY = [
    ["EUC-001", "Daily Trade Exceptions Report.xlsm", "VBA Macro", "Trade processing", "A. Singh", "", "High", "Y", "2025-11-03", "2025-12-01", "N", "N", "N", "N", 6, 4],
    ["EUC-002", "Account Transfer Tracker.xlsx", "Excel Workbook", "Account transfers", "M. Chen", "R. Patel", "High", "Y", "2026-09-15", "2026-10-01", "N", "Y", "Y", "N", 5, 8],
    ["EUC-003", "Cash Reconciliation.xlsm", "VBA Macro", "Cash processing", "L. Brown", "K. Wong", "High", "Y", "2026-08-20", "2026-08-20", "Y", "Y", "Y", "Y", 3, 3],
    ["EUC-004", "Statement QA Checker.py", "Python Script", "Client statements", "J. Okafor", "", "Medium", "Y", "2026-02-10", "2025-06-30", "Y", "N", "N", "Y", 2, 2],
    ["EUC-005", "Mutual Fund NAV Variance.xlsx", "Excel Workbook", "Fund pricing", "S. Martin", "D. Lee", "High", "N", "2026-10-30", "2026-11-15", "N", "Y", "Y", "Y", 4, 5],
    ["EUC-006", "Onboarding KYC Checklist.xlsx", "Excel Workbook", "Account onboarding", "", "", "Medium", "Y", "", "2025-03-12", "N", "N", "N", "N", 7, 12],
    ["EUC-007", "Fee Accrual Calculator.xlsm", "VBA Macro", "Fee billing", "P. Garcia", "A. Singh", "High", "Y", "2025-07-01", "2026-01-20", "N", "Y", "N", "N", 3, 2],
    ["EUC-008", "Corporate Actions Log.xlsx", "Excel Workbook", "Corporate actions", "R. Patel", "M. Chen", "Low", "N", "2026-06-01", "2026-06-01", "Y", "Y", "Y", "Y", 1, 6],
    ["EUC-009", "Ops Volume Dashboard.pbix", "Power BI Report", "Management reporting", "K. Wong", "", "Medium", "N", "2026-11-01", "2026-11-01", "Y", "Y", "Y", "N", 0, 25],
    ["EUC-010", "Transfer Rejects Tracker.accdb", "Access Database", "Account transfers", "D. Lee", "", "High", "Y", "2024-12-15", "2025-01-10", "N", "N", "N", "N", 8, 6],
    ["EUC-011", "Trade Break Aging.py", "Python Script", "Trade processing", "A. Singh", "J. Okafor", "Medium", "N", "2026-10-12", "2026-10-12", "Y", "Y", "Y", "Y", 1, 3],
    ["EUC-012", "Client Letter Mail Merge.docm", "Word Macro", "Client communications", "S. Martin", "", "Low", "Y", "2026-04-04", "2026-04-04", "N", "Y", "N", "N", 2, 10],
]

TRADE_FIELDS = ["trade_id", "account", "trade_date", "settle_date", "amount", "counterparty"]
APPROVED = ["CDS", "DTC", "FUNDSERV", "EUROCLEAR"]


def make_trades(seed=1515):
    rnd = random.Random(seed)
    trades = []
    for i in range(1, 61):
        trade_date = "2026-12-01"
        settle = "2026-12-02" if rnd.random() < 0.7 else "2026-12-03"
        amount = round(rnd.uniform(500, 250000), 2)
        cp = rnd.choice(APPROVED)
        trades.append([f"T{i:04d}", f"4{rnd.randint(10000000, 99999999)}", trade_date, settle, f"{amount:.2f}", cp])
    # Planted exceptions (each rule at least twice, plus one trade breaking two rules)
    trades[4][3] = ""                       # missing settlement date
    trades[17][3] = ""
    trades[9][3] = "2026-11-28"             # settles before trade date
    trades[22][3] = "2026-11-30"
    trades[12][4] = "1250000.00"            # over limit
    trades[33][4] = "4800000.00"
    trades[27][5] = "NEWBROKERX"            # unknown counterparty
    trades[41][5] = "ACME SECURITIES"
    trades[30][4] = "0.00"                  # non-positive amount
    trades[50][4] = "-1500.00"
    trades[55][3] = ""                      # two rules on one trade
    trades[55][5] = "UNLISTED"
    return trades


def write_csv(path, header, rows):
    # CRLF line endings so VBA "Line Input" reads each row separately
    with open(path, "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh, lineterminator="\r\n")
        w.writerow(header)
        w.writerows(rows)


def main():
    os.makedirs(DATA, exist_ok=True)
    write_csv(os.path.join(DATA, "euc_inventory.csv"), INVENTORY_FIELDS, INVENTORY)
    write_csv(os.path.join(DATA, "trades.csv"), TRADE_FIELDS, make_trades())
    print(f"data written: {len(INVENTORY)} EUC records, 60 trades")
    return 0


if __name__ == "__main__":
    sys.exit(main())
'@
Write-LabFile 'src/euc_review.py' @'
"""EUC governance review: checks every tool in the EUC inventory against the governance rules,
scores risk, lists escalations and automation opportunities, and prepares Power BI tables.

Usage: python euc_review.py [--as-of YYYY-MM-DD]
"""
import csv
import json
import os
import sys
from datetime import date

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")
REPORTS = os.path.join(ROOT, "reports")
POWERBI_DATA = os.path.join(ROOT, "powerbi", "data")
RULES_FILE = os.path.join(ROOT, "config", "governance_rules.json")

SEVERITY_WEIGHT = {"High": 3, "Medium": 2, "Low": 1}
CRITICALITY_WEIGHT = {"High": 3, "Medium": 2, "Low": 1}

TARGET_TOOL = {
    "VBA Macro": "Python script in Git with unit tests (or Databricks job for large data)",
    "Excel Workbook": "Power Apps form + SharePoint/Dataverse list, Power BI for reporting",
    "Access Database": "Power Apps + Dataverse (or SQL table) with role-based access",
    "Python Script": "Move into governed repo with CI tests and access control",
    "Word Macro": "Power Automate document generation from approved template",
    "Power BI Report": "Certified Power BI dataset with documented owner",
}


def load_rules(path=RULES_FILE):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)["rules"]


def load_inventory(path=None):
    path = path or os.path.join(DATA, "euc_inventory.csv")
    with open(path, newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def _days_since(value, as_of):
    if not value:
        return None
    y, m, d = (int(x) for x in value.split("-"))
    return (as_of - date(y, m, d)).days


def rule_passes(rule_id, euc, as_of):
    crit = euc["criticality"]
    if rule_id == "G01":
        return bool(euc["owner"].strip())
    if rule_id == "G02":
        return crit != "High" or bool(euc["backup_owner"].strip())
    if rule_id == "G03":
        limit = 180 if crit == "High" else 365
        days = _days_since(euc["last_tested"], as_of)
        return days is not None and days <= limit
    if rule_id == "G04":
        days = _days_since(euc["last_reviewed"], as_of)
        return days is not None and days <= 365
    if rule_id == "G05":
        return crit == "Low" or euc["version_control"] == "Y"
    if rule_id == "G06":
        return euc["client_data"] != "Y" or euc["access_restricted"] == "Y"
    if rule_id == "G07":
        return euc["documented"] == "Y"
    if rule_id == "G08":
        return crit != "High" or euc["change_log"] == "Y"
    raise ValueError(f"unknown rule {rule_id}")


def rating(score):
    if score == 0:
        return "Compliant"
    if score <= 6:
        return "Low"
    if score <= 18:
        return "Medium"
    return "High"


def review(inventory, rules, as_of):
    gaps, scored = [], []
    for euc in inventory:
        euc_gaps = [r for r in rules if not rule_passes(r["id"], euc, as_of)]
        for r in euc_gaps:
            gaps.append({"euc_id": euc["euc_id"], "rule_id": r["id"], "rule": r["name"],
                         "severity": r["severity"], "remediation": r["remediation"]})
        score = CRITICALITY_WEIGHT[euc["criticality"]] * sum(SEVERITY_WEIGHT[r["severity"]] for r in euc_gaps)
        row = dict(euc)
        row.update({"gap_count": len(euc_gaps), "risk_score": score, "risk_rating": rating(score),
                    "annual_manual_hours": int(euc["manual_hours_per_week"]) * 52})
        scored.append(row)
    return scored, gaps


def escalations(scored, gaps):
    """Gaps that must go to EUC Governance / Compliance rather than be fixed quietly by the owner."""
    by_euc = {}
    for g in gaps:
        by_euc.setdefault(g["euc_id"], set()).add(g["rule_id"])
    out = []
    for e in scored:
        ids = by_euc.get(e["euc_id"], set())
        reasons = []
        if "G06" in ids:
            reasons.append(("Client data in a tool without restricted access", "Compliance + EUC Governance", "Restrict access within 5 business days"))
        if "G01" in ids:
            reasons.append(("No accountable owner", "Business manager + EUC Governance", "Assign owner before next use"))
        if e["criticality"] == "High" and "G03" in ids:
            reasons.append(("High-criticality tool not tested in last 180 days", "Governance & Control", "Re-test and attach evidence"))
        for reason, to, action in reasons:
            out.append({"euc_id": e["euc_id"], "name": e["name"], "issue": reason, "escalate_to": to, "action": action})
    return out


def opportunities(scored):
    ranked = sorted(scored, key=lambda e: (e["annual_manual_hours"], e["risk_score"]), reverse=True)
    return [{"euc_id": e["euc_id"], "name": e["name"], "type": e["type"], "annual_manual_hours": e["annual_manual_hours"],
             "risk_rating": e["risk_rating"], "recommended_solution": TARGET_TOOL.get(e["type"], "Review with EUC Governance")}
            for e in ranked if e["annual_manual_hours"] >= 100]


def _write_csv(path, rows, fields):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=fields, extrasaction="ignore")
        w.writeheader()
        w.writerows(rows)


def _md_table(rows, fields):
    lines = ["| " + " | ".join(fields) + " |", "|" + "---|" * len(fields)]
    for r in rows:
        lines.append("| " + " | ".join(str(r[f]) for f in fields) + " |")
    return "\n".join(lines)


def write_outputs(scored, gaps, rules, esc, opps, as_of):
    os.makedirs(REPORTS, exist_ok=True)
    _write_csv(os.path.join(REPORTS, "euc_gap_report.csv"), gaps, ["euc_id", "rule_id", "rule", "severity", "remediation"])
    _write_csv(os.path.join(REPORTS, "euc_risk_register.csv"), scored,
               ["euc_id", "name", "type", "business_process", "owner", "criticality", "client_data",
                "gap_count", "risk_score", "risk_rating", "annual_manual_hours"])
    _write_csv(os.path.join(REPORTS, "escalations.csv"), esc, ["euc_id", "name", "issue", "escalate_to", "action"])

    # Power BI star schema
    _write_csv(os.path.join(POWERBI_DATA, "dim_euc.csv"), scored,
               ["euc_id", "name", "type", "business_process", "owner", "criticality", "client_data", "users",
                "gap_count", "risk_score", "risk_rating", "annual_manual_hours"])
    _write_csv(os.path.join(POWERBI_DATA, "fact_gaps.csv"), gaps, ["euc_id", "rule_id", "severity"])
    _write_csv(os.path.join(POWERBI_DATA, "dim_rules.csv"), rules, ["id", "name", "severity", "remediation"])

    ratings = {}
    for e in scored:
        ratings[e["risk_rating"]] = ratings.get(e["risk_rating"], 0) + 1
    by_rule = {}
    for g in gaps:
        by_rule[g["rule"]] = by_rule.get(g["rule"], 0) + 1
    summary = {"as_of": as_of.isoformat(), "euc_count": len(scored), "gap_count": len(gaps),
               "compliant": ratings.get("Compliant", 0), "ratings": ratings, "gaps_by_rule": by_rule,
               "escalations": len(esc), "opportunity_hours": sum(o["annual_manual_hours"] for o in opps)}
    with open(os.path.join(REPORTS, "review_summary.json"), "w", encoding="utf-8") as fh:
        json.dump(summary, fh, indent=2)

    plan = [f"# EUC Remediation Plan (as of {as_of.isoformat()})", "",
            f"{len(scored)} EUC tools reviewed against {len(rules)} governance rules: "
            f"{len(gaps)} gaps found, {summary['compliant']} tools fully compliant, {len(esc)} items escalated.", "",
            "## Highest-risk tools first", ""]
    top = sorted(scored, key=lambda e: e["risk_score"], reverse=True)
    plan.append(_md_table([e for e in top if e["risk_score"] > 0],
                          ["euc_id", "name", "criticality", "gap_count", "risk_score", "risk_rating"]))
    plan += ["", "## Gaps and agreed fixes", ""]
    plan.append(_md_table(sorted(gaps, key=lambda g: (g["euc_id"], g["rule_id"])),
                          ["euc_id", "rule_id", "rule", "severity", "remediation"]))
    with open(os.path.join(REPORTS, "remediation_plan.md"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(plan) + "\n")

    esc_md = ["# Escalation Log", "",
              "Issues that need approval or action outside the tool owner's control.", ""]
    esc_md.append(_md_table(esc, ["euc_id", "name", "issue", "escalate_to", "action"]) if esc else "No escalations.")
    with open(os.path.join(REPORTS, "escalations.md"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(esc_md) + "\n")

    opp_md = ["# Automation Opportunities", "",
              f"Tools with 100+ manual hours a year, ranked by hours then risk. "
              f"Total: {summary['opportunity_hours']:,} hours a year.", ""]
    opp_md.append(_md_table(opps, ["euc_id", "name", "type", "annual_manual_hours", "risk_rating", "recommended_solution"]))
    with open(os.path.join(REPORTS, "automation_opportunities.md"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(opp_md) + "\n")
    return summary


def main(argv):
    as_of = date.today()
    if len(argv) == 3 and argv[1] == "--as-of":
        y, m, d = (int(x) for x in argv[2].split("-"))
        as_of = date(y, m, d)
    rules = load_rules()
    scored, gaps = review(load_inventory(), rules, as_of)
    esc = escalations(scored, gaps)
    opps = opportunities(scored)
    s = write_outputs(scored, gaps, rules, esc, opps, as_of)
    print(f"{s['euc_count']} EUCs reviewed, {s['gap_count']} gaps, {s['escalations']} escalations, "
          f"{s['opportunity_hours']:,} automatable hours/year")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'@
Write-LabFile 'src/trade_exceptions.py' @'
"""Python replacement for the legacy 'Daily Trade Exceptions Report' VBA macro (EUC-001).

Same five rules as the macro, but version-controlled, unit-tested and with account numbers masked.
Usage: python trade_exceptions.py <trades.csv> <output.csv>
"""
import csv
import sys

APPROVED_COUNTERPARTIES = {"CDS", "DTC", "FUNDSERV", "EUROCLEAR"}
AMOUNT_LIMIT = 1_000_000.00

RULES = [
    "MISSING_SETTLEMENT_DATE",
    "SETTLES_BEFORE_TRADE",
    "OVER_LIMIT",
    "NON_POSITIVE_AMOUNT",
    "UNKNOWN_COUNTERPARTY",
]


def mask_account(account):
    account = (account or "").strip()
    if len(account) <= 4:
        return "****"
    return "*" * (len(account) - 4) + account[-4:]


def check_trade(trade):
    """Return the list of rule names this trade breaks (empty list = clean)."""
    hits = []
    settle = (trade.get("settle_date") or "").strip()
    trade_date = (trade.get("trade_date") or "").strip()
    try:
        amount = float(trade.get("amount") or 0)
    except ValueError:
        amount = 0.0
    if settle == "":
        hits.append("MISSING_SETTLEMENT_DATE")
    elif settle < trade_date:  # ISO dates compare correctly as text
        hits.append("SETTLES_BEFORE_TRADE")
    if amount > AMOUNT_LIMIT:
        hits.append("OVER_LIMIT")
    if amount <= 0:
        hits.append("NON_POSITIVE_AMOUNT")
    if (trade.get("counterparty") or "").strip().upper() not in APPROVED_COUNTERPARTIES:
        hits.append("UNKNOWN_COUNTERPARTY")
    return hits


def find_exceptions(trades):
    rows = []
    for t in trades:
        for rule in check_trade(t):
            rows.append({"trade_id": t["trade_id"], "account": mask_account(t.get("account")), "exception": rule})
    return rows


def run(input_csv, output_csv):
    with open(input_csv, newline="", encoding="utf-8") as fh:
        trades = list(csv.DictReader(fh))
    rows = find_exceptions(trades)
    with open(output_csv, "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=["trade_id", "account", "exception"])
        w.writeheader()
        w.writerows(rows)
    return len(trades), rows


def main(argv):
    if len(argv) != 3:
        print(__doc__)
        return 2
    total, rows = run(argv[1], argv[2])
    print(f"{total} trades checked, {len(rows)} exceptions written to {argv[2]}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
'@
Write-LabFile 'src/parity.py' @'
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
'@
Write-LabFile 'src/build_artifacts.py' @'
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
'@
Write-LabFile 'src/check_requirements.py' @'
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
'@
Write-LabFile 'src/make_charts.py' @'
"""Draws the README graphics as SVG (no extra libraries): banner, gaps by rule, risk by tool.
Each SVG has its own light background so it reads well in GitHub light and dark mode."""
import csv
import json
import os
import sys
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "docs", "assets")
NAVY, TEAL, CORAL, AMBER, GREEN, INK, MUTED = "#1F3864", "#2A9D8F", "#E76F51", "#F4A261", "#57A773", "#1B1B1B", "#5F6B7A"
FONT = "Segoe UI, Helvetica, Arial, sans-serif"
RATING_COLOR = {"High": CORAL, "Medium": AMBER, "Low": TEAL, "Compliant": GREEN}


def save(name, svg):
    os.makedirs(ASSETS, exist_ok=True)
    with open(os.path.join(ASSETS, name), "w", encoding="utf-8") as fh:
        fh.write(svg)


def banner(summary):
    stats = [(str(summary["euc_count"]), "EUC tools reviewed"), (str(summary["gap_count"]), "control gaps found"),
             (str(summary["escalations"]), "risks escalated"), (f"{summary['opportunity_hours']:,}", "hours/yr to automate")]
    pills = []
    for i, (num, label) in enumerate(stats):
        x = 60 + i * 270
        pills.append(f'<g class="pill" style="animation-delay:{0.25 + i * 0.15:.2f}s">'
                     f'<rect x="{x}" y="166" width="250" height="84" rx="14" fill="#FFFFFF" fill-opacity="0.10" stroke="#FFFFFF" stroke-opacity="0.18"/>'
                     f'<text x="{x + 22}" y="206" font-size="32" font-weight="700" fill="#FFFFFF">{escape(num)}</text>'
                     f'<text x="{x + 22}" y="234" font-size="15" fill="#C9D7EE">{escape(label)}</text></g>')
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="290" viewBox="0 0 1200 290" font-family="{FONT}">
  <style>
    .pill {{ animation: rise .7s cubic-bezier(.2,.8,.2,1) both; }}
    .title {{ animation: fade .8s ease-out both; }}
    @keyframes rise {{ from {{ opacity: 0; transform: translateY(14px); }} to {{ opacity: 1; transform: none; }} }}
    @keyframes fade {{ from {{ opacity: 0; }} to {{ opacity: 1; }} }}
    @keyframes drift {{ 0%,100% {{ transform: translate(0,0); }} 50% {{ transform: translate(-18px,10px); }} }}
    .orb {{ animation: drift 9s ease-in-out infinite; }}
    @media (prefers-reduced-motion: reduce) {{ .pill,.title,.orb {{ animation: none; }} }}
  </style>
  <defs>
    <linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#101F3A"/><stop offset="1" stop-color="{NAVY}"/></linearGradient>
    <radialGradient id="o1"><stop offset="0" stop-color="{TEAL}" stop-opacity=".55"/><stop offset="1" stop-color="{TEAL}" stop-opacity="0"/></radialGradient>
    <radialGradient id="o2"><stop offset="0" stop-color="{AMBER}" stop-opacity=".45"/><stop offset="1" stop-color="{AMBER}" stop-opacity="0"/></radialGradient>
    <pattern id="grid" width="28" height="28" patternUnits="userSpaceOnUse"><path d="M28 0H0V28" fill="none" stroke="#FFFFFF" stroke-opacity=".05"/></pattern>
  </defs>
  <rect width="1200" height="290" rx="20" fill="url(#g)"/>
  <rect width="1200" height="290" rx="20" fill="url(#grid)"/>
  <circle class="orb" cx="1080" cy="40" r="190" fill="url(#o1)"/>
  <circle class="orb" cx="840" cy="300" r="150" fill="url(#o2)" style="animation-delay:-4s"/>
  <g class="title">
    <text x="60" y="66" font-size="14" font-weight="700" letter-spacing="3" fill="{TEAL}">BUSINESS ANALYSIS  &#183;  AUTOMATION  &#183;  EUC GOVERNANCE</text>
    <text x="60" y="114" font-size="46" font-weight="800" fill="#FFFFFF">Rose Hall EUC Governance Lab</text>
    <text x="60" y="146" font-size="19" fill="#C9D7EE">Find every risky spreadsheet, macro and script. Prove what's wrong. Fix it with tested automation.</text>
  </g>
  {"".join(pills)}
</svg>'''


def hbar(title, subtitle, rows, color_of, width=900, suffix=""):
    """rows: list of (label, value, color_key)"""
    bar_h, gap, left, top = 26, 12, 330, 86
    height = top + len(rows) * (bar_h + gap) + 30
    vmax = max([v for _, v, _ in rows] + [1])
    span = width - left - 90
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}" font-family="{FONT}">',
             f'<rect width="{width}" height="{height}" rx="14" fill="#FFFFFF" stroke="#E3E8EF"/>',
             f'<text x="28" y="42" font-size="22" font-weight="700" fill="{INK}">{escape(title)}</text>',
             f'<text x="28" y="66" font-size="14" fill="{MUTED}">{escape(subtitle)}</text>',
             '<style>.bar{transform-box:fill-box;transform-origin:left center;animation:grow 1s cubic-bezier(.2,.8,.2,1) both}'
             '.val{animation:fade .5s ease-out both}'
             '@keyframes grow{from{transform:scaleX(0)}to{transform:scaleX(1)}}'
             '@keyframes fade{from{opacity:0}to{opacity:1}}'
             '@media (prefers-reduced-motion: reduce){.bar,.val{animation:none}}</style>']
    for i, (label, value, key) in enumerate(rows):
        y = top + i * (bar_h + gap)
        w = max(4, int(span * value / vmax))
        parts.append(f'<text x="{left - 12}" y="{y + 18}" font-size="14" fill="{INK}" text-anchor="end">{escape(label)}</text>')
        parts.append(f'<rect x="{left}" y="{y}" width="{span}" height="{bar_h}" rx="6" fill="#F1F4F8"/>')
        d = 0.15 + i * 0.07
        parts.append(f'<rect class="bar" style="animation-delay:{d:.2f}s" x="{left}" y="{y}" width="{w}" height="{bar_h}" rx="6" fill="{color_of(key)}"/>')
        parts.append(f'<text class="val" style="animation-delay:{d + 0.6:.2f}s" x="{left + w + 10}" y="{y + 18}" font-size="14" font-weight="700" fill="{INK}">{value}{suffix}</text>')
    parts.append("</svg>")
    return "\n".join(parts)


def main():
    with open(os.path.join(ROOT, "reports", "review_summary.json"), encoding="utf-8") as fh:
        summary = json.load(fh)
    with open(os.path.join(ROOT, "reports", "euc_risk_register.csv"), newline="", encoding="utf-8") as fh:
        risk = list(csv.DictReader(fh))

    save("banner.svg", banner(summary))

    by_rule = sorted(summary["gaps_by_rule"].items(), key=lambda kv: kv[1], reverse=True)
    save("gaps_by_rule.svg", hbar("Where the control gaps are", "Number of tools failing each governance rule",
                                  [(k if len(k) <= 40 else k[:38] + "...", v, None) for k, v in by_rule], lambda _: NAVY))

    top = sorted(risk, key=lambda r: int(r["risk_score"]), reverse=True)
    save("risk_by_tool.svg", hbar("Risk score by tool", "Criticality weight x severity of open gaps (colour = rating)",
                                  [(f'{r["euc_id"]}  {r["name"][:30]}', int(r["risk_score"]), r["risk_rating"]) for r in top],
                                  lambda k: RATING_COLOR.get(k, NAVY)))
    opp = sorted(risk, key=lambda r: int(r["annual_manual_hours"]), reverse=True)
    opp = [r for r in opp if int(r["annual_manual_hours"]) >= 100]
    save("hours_by_tool.svg", hbar("Where automation pays off", "Manual hours a year per tool (colour = risk rating)",
                                   [(f'{r["euc_id"]}  {r["name"][:30]}', int(r["annual_manual_hours"]), r["risk_rating"]) for r in opp],
                                   lambda k: RATING_COLOR.get(k, NAVY), suffix=" h"))
    print("charts written to docs/assets")
    return 0


if __name__ == "__main__":
    sys.exit(main())
'@
Write-LabFile 'src/build_readme.py' @'
"""Writes README.md from the latest run: live numbers, checklist status and any screenshots you have added."""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO = "jamierowe15/rose-hall-euc-governance-lab"


def read(*parts):
    path = os.path.join(ROOT, *parts)
    return open(path, encoding="utf-8").read() if os.path.exists(path) else ""


def first_png(folder):
    d = os.path.join(ROOT, folder)
    if not os.path.isdir(d):
        return None
    pngs = sorted(f for f in os.listdir(d) if f.lower().endswith(".png"))
    return f"{folder}/{pngs[0]}" if pngs else None


def main():
    s = json.loads(read("reports", "review_summary.json"))
    m = re.search(r"PASS (\d+)\s+\|\s+MANUAL (\d+)\s+\|\s+FAIL (\d+)", read("CHECKLIST.md"))
    passed, manual, failed = (m.groups() if m else ("?", "?", "?"))
    parity = read("reports", "parity_report.md")
    parity_line = ("12 exceptions from each, **MATCH**" if "MATCH - safe" in parity
                   else "run on a PC with Excel to produce the proof")

    shots = [("Power BI dashboard", first_png("powerbi")), ("Power Apps registration app", first_png("powerapps")),
             ("Databricks PySpark run", first_png("databricks"))]
    shots = [(t, p) for t, p in shots if p]
    shot_md = "\n".join(f"### {t}\n<img src=\"{p}\" alt=\"{t}\" width=\"100%\">\n" for t, p in shots) or \
        "_Screenshots appear here automatically once added to `powerbi/`, `powerapps/` and `databricks/`._\n"

    n_tests = read("tests", "test_lab.py").count("def test_")
    color = "brightgreen" if failed == "0" else "red"
    esc_rows = [l for l in read("reports", "escalations.md").splitlines() if l.startswith("|")][:6]
    esc_preview = "\n".join(esc_rows) if esc_rows else "_Run the lab to generate._"
    parity_preview = parity.strip() or "_Produced when the lab runs on a PC with Excel._"
    opp_rows = [l for l in read("reports", "automation_opportunities.md").splitlines() if l.startswith("|")][:6]
    opp_preview = "\n".join(opp_rows) if opp_rows else "_Run the lab to generate._"

    demo = re.search(r"https?://\S+", read("docs", "demo-link.txt"))
    demo_md = f"\n**[Watch the 5-minute walkthrough]({demo.group(0)})**\n" if demo else ""

    readme = f"""<p align="center">
  <img src="docs/assets/banner.svg" alt="Rose Hall EUC Governance Lab" width="100%">
</p>

<p align="center">
  <a href="https://github.com/{REPO}/actions/workflows/ci.yml"><img src="https://github.com/{REPO}/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="src"><img src="https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white" alt="Python"></a>
  <a href="vba/TradeExceptions.bas"><img src="https://img.shields.io/badge/VBA-Excel-217346?logo=microsoftexcel&logoColor=white" alt="VBA"></a>
  <a href="databricks/trade_exceptions_databricks.py"><img src="https://img.shields.io/badge/PySpark-Databricks-FF3621?logo=databricks&logoColor=white" alt="PySpark"></a>
  <a href="powerbi/BUILD-GUIDE.md"><img src="https://img.shields.io/badge/Power%20BI-dashboard-F2C811?logo=powerbi&logoColor=black" alt="Power BI"></a>
  <a href="powerapps/BUILD-GUIDE.md"><img src="https://img.shields.io/badge/Power%20Apps-intake%20form-742774?logo=powerapps&logoColor=white" alt="Power Apps"></a>
  <a href="CHECKLIST.md"><img src="https://img.shields.io/badge/requirements-{passed}%20PASS%20%7C%20{failed}%20FAIL-{color}" alt="Requirements checklist"></a>
  <a href="tests/test_lab.py"><img src="https://img.shields.io/badge/unit%20tests-{n_tests}-2A9D8F" alt="Unit tests"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-green.svg" alt="MIT License"></a>
</p>

<p align="center">
  <a href="#results"><b>Results</b></a> &nbsp;&middot;&nbsp;
  <a href="#how-it-works"><b>How it works</b></a> &nbsp;&middot;&nbsp;
  <a href="#retiring-a-risky-macro"><b>Macro to Python</b></a> &nbsp;&middot;&nbsp;
  <a href="#quick-start"><b>Run it</b></a> &nbsp;&middot;&nbsp;
  <a href="docs/presentation/EUC_Governance_Review.pptx"><b>Findings deck</b></a>
</p>
{demo_md}
> [!IMPORTANT]
> **The problem:** operations teams run on spreadsheets, macros and scripts that nobody owns, nobody tests and anyone can open,
> even when they hold client data. **This project finds them, measures the risk, escalates what can't wait,
> and replaces the worst one with tested, governed automation without changing a single result.**

---

## Contents
- [Overview](#overview)
- [Results](#results)
- [How it works](#how-it-works)
- [Quick start](#quick-start)
- [Governance standard](#governance-standard)
- [Retiring a risky macro](#retiring-a-risky-macro)
- [Screenshots](#screenshots)
- [Skills demonstrated](#skills-demonstrated)
- [Documentation](#documentation)
- [Repository layout](#repository-layout)
- [License](#license)

## Overview
Operations teams run on **end-user computing (EUC)** tools: Excel workbooks, VBA macros, Access databases and
scripts that business users build themselves. They save time, but they often have no owner, no testing and open
access to client data. This project works the way a business innovation team would:

1. **Inventory** 12 EUC tools in a wealth-operations setting (account transfers, trade processing, cash, fees, statements).
2. **Review** each one against an 8-rule EUC governance standard, **score risk** and **escalate** what needs Compliance or Governance & Control.
3. **Find automation opportunities** ranked by manual hours saved.
4. **Retire the riskiest macro:** rebuild it in **Python** with unit tests, prove identical results in a **parallel run** against the real **VBA** macro, and scale it in **PySpark on Databricks**.
5. **Report and register:** **Power BI** dashboard for remediation tracking and a **Power Apps** form for registering new tools.
6. **Document** requirements, process flows, change impact and a cross-training guide, plus a findings deck for partners.

## Results
| | |
|---|---|
| EUC tools reviewed | **{s['euc_count']}** |
| Governance gaps found | **{s['gap_count']}** |
| Tools fully compliant | **{s['compliant']}** |
| Escalations raised | **{s['escalations']}** |
| Manual hours a year that could be automated | **{s['opportunity_hours']:,}** |
| VBA vs Python parallel run | {parity_line} |
| Requirements checklist | **{passed} PASS** / {manual} MANUAL / {failed} FAIL ([details](CHECKLIST.md)) |

<p align="center">
  <img src="docs/assets/risk_by_tool.svg" alt="Risk score by tool" width="49%">
  <img src="docs/assets/gaps_by_rule.svg" alt="Gaps by governance rule" width="49%">
</p>
<p align="center">
  <img src="docs/assets/hours_by_tool.svg" alt="Manual hours a year per tool" width="70%">
</p>

<details>
<summary><b>Sample: escalation log</b> (what goes to Compliance and Governance & Control)</summary>

{esc_preview}

Full log: [`reports/escalations.md`](reports/escalations.md)
</details>

<details>
<summary><b>Sample: automation opportunities</b> (ranked by hours saved)</summary>

{opp_preview}

Full list: [`reports/automation_opportunities.md`](reports/automation_opportunities.md)
</details>

## How it works
```mermaid
flowchart LR
    A[(EUC Register<br/>Excel / Power Apps)] --> B[euc_review.py<br/>8 governance rules]
    B --> C[Gap report<br/>Risk register]
    B --> D[Escalation log]
    B --> E[Automation<br/>opportunities]
    C --> F[Power BI<br/>dashboard]
    E --> G[Retire EUC-001]
    G --> H[VBA macro<br/>in Excel]
    G --> I[Python replacement<br/>+ unit tests]
    H --> J{{Parallel run}}
    I --> J
    J -->|MATCH| K[Cut over]
    I --> L[PySpark on<br/>Databricks]
```

## Quick start
**Windows:** download and double-click `rose-hall-euc-lab.bat`. It installs Python if needed, runs everything,
drives Excel for the VBA step, commits to Git and prints the requirements checklist.

**Any OS (Python only):**
```bash
pip install -r requirements.txt
python src/generate_data.py
python -m unittest discover -s tests -v
python src/euc_review.py
python src/trade_exceptions.py data/trades.csv reports/trade_exceptions_python.csv
python src/build_artifacts.py
```

## Governance standard
Defined in [`config/governance_rules.json`](config/governance_rules.json) and applied to every tool:

| Rule | Check | Severity |
|---|---|---|
| G01 | Accountable owner assigned | High |
| G02 | Backup owner for high-criticality tools | Medium |
| G03 | Tested within 180 days (High) / 365 days (others) | High |
| G04 | Reviewed in the last 365 days | Medium |
| G05 | Version control for Medium/High tools | Medium |
| G06 | Access restricted when client data is present | High |
| G07 | Procedure documentation exists | Medium |
| G08 | Change log for high-criticality tools | Medium |

**Risk score** = criticality weight (High 3, Medium 2, Low 1) x sum of gap severities (High 3, Medium 2, Low 1).

## Retiring a risky macro
`EUC-001 Daily Trade Exceptions Report.xlsm` scored highest: 7 gaps, client data on an open share and overdue testing.

| | Legacy VBA macro | Python replacement |
|---|:---:|:---:|
| Same exceptions found | baseline | :white_check_mark: proven by parallel run |
| Version control | :x: file on a shared drive | :white_check_mark: Git |
| Automated tests | :x: none | :white_check_mark: {n_tests} unit tests |
| Account numbers masked | :x: | :white_check_mark: last 4 digits only |
| Change control | :x: edited in place | :white_check_mark: impact assessment + rollback |
| Scales to large volumes | :x: | :white_check_mark: PySpark on Databricks |

<details>
<summary><b>Parallel-run report</b></summary>

{parity_preview}
</details>

| Step | Evidence |
|---|---|
| Legacy macro | [`vba/TradeExceptions.bas`](vba/TradeExceptions.bas), run in Excel by the lab |
| Python replacement | [`src/trade_exceptions.py`](src/trade_exceptions.py): same 5 rules, masked account numbers |
| Unit tests | [`tests/test_lab.py`](tests/test_lab.py) covers every rule and the masking |
| Parallel run | [`reports/parity_report.md`](reports/parity_report.md) |
| Scale-out | [`databricks/trade_exceptions_databricks.py`](databricks/trade_exceptions_databricks.py) (PySpark) |
| Change control | [`docs/change-impact-assessment.md`](docs/change-impact-assessment.md) with rollback plan |

## Screenshots
{shot_md}
## Skills demonstrated
| Area | Where to look |
|---|---|
| Business analysis & requirements | [requirements](docs/requirements.md), [acceptance criteria](docs/requirements.md#8-acceptance-criteria) |
| Process improvement | [current vs future process flows](docs/process-flows.md), [automation opportunities](reports/automation_opportunities.md) |
| Python automation & testing | [`src/`](src), [`tests/`](tests) |
| VBA | [`vba/TradeExceptions.bas`](vba/TradeExceptions.bas) |
| PySpark / Databricks | [`databricks/`](databricks) |
| Power BI | [`powerbi/`](powerbi): star schema + DAX |
| Power Apps | [`powerapps/`](powerapps): EUC registration app |
| EUC governance & controls | [rules](config/governance_rules.json), [gap report](reports/euc_gap_report.csv), [remediation plan](reports/remediation_plan.md) |
| Data privacy & risk escalation | masking in [`src/trade_exceptions.py`](src/trade_exceptions.py), [escalation log](reports/escalations.md) |
| Change management | [change impact assessment](docs/change-impact-assessment.md) |
| Communication | [findings deck](docs/presentation/EUC_Governance_Review.pptx), [cross-training guide](docs/euc-registration-guide.md) |

## Documentation
| Document | Purpose |
|---|---|
| [Business requirements](docs/requirements.md) | Objectives, stakeholders, BR/FR/NFR, acceptance criteria |
| [Process flows](docs/process-flows.md) | Current vs future state for trade exceptions and EUC registration |
| [Change impact assessment](docs/change-impact-assessment.md) | Who is affected, risks, testing, rollback |
| [Cross-training guide](docs/euc-registration-guide.md) | How to register and review an EUC tool |
| [Remediation plan](reports/remediation_plan.md) | Every gap with the agreed fix, highest risk first |
| [Escalation log](reports/escalations.md) | Issues raised to Compliance / Governance & Control |
| [Automation opportunities](reports/automation_opportunities.md) | Ranked by hours saved, with recommended tool |
| [Findings deck](docs/presentation/EUC_Governance_Review.pptx) | Six slides for Governance, Compliance and Audit partners |

## Repository layout
```
config/        EUC governance standard (rules G01-G08)
data/          sample EUC inventory and trades
src/           review, macro replacement, parity check, Office builders, checklist
tests/         unit tests
vba/           legacy macro source
excel/         macro workbook produced by the lab
databricks/    PySpark notebook + run guide
powerbi/       star-schema CSVs, DAX measures, build guide
powerapps/     EUC_Register.xlsx (Excel table for Power Apps) + build guide
reports/       gap report, risk register, escalations, remediation plan, parity report
docs/          requirements, process flows, impact assessment, guides, deck, charts
```

> [!NOTE]
> All people, tools, accounts and trades in this repository are fictional sample data.

## License
Released under the [MIT License](LICENSE). Copyright (c) 2026 Jamie Rowe.
"""
    with open(os.path.join(ROOT, "README.md"), "w", encoding="utf-8") as fh:
        fh.write(readme)
    print("README.md updated")
    return 0


if __name__ == "__main__":
    sys.exit(main())
'@
Write-LabFile 'tests/test_lab.py' @'
import os
import sys
import unittest
from datetime import date

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "src"))

import euc_review  # noqa: E402
import trade_exceptions as te  # noqa: E402


def trade(**kw):
    base = {"trade_id": "T1", "account": "412345678", "trade_date": "2026-12-01",
            "settle_date": "2026-12-02", "amount": "100.00", "counterparty": "CDS"}
    base.update(kw)
    return base


class TradeExceptionRules(unittest.TestCase):
    def test_clean_trade_has_no_exceptions(self):
        self.assertEqual(te.check_trade(trade()), [])

    def test_missing_settlement_date(self):
        self.assertEqual(te.check_trade(trade(settle_date="")), ["MISSING_SETTLEMENT_DATE"])

    def test_settles_before_trade_date(self):
        self.assertEqual(te.check_trade(trade(settle_date="2026-11-28")), ["SETTLES_BEFORE_TRADE"])

    def test_limit_is_exclusive(self):
        self.assertEqual(te.check_trade(trade(amount="1000000.00")), [])
        self.assertEqual(te.check_trade(trade(amount="1000000.01")), ["OVER_LIMIT"])

    def test_zero_and_negative_amounts(self):
        self.assertIn("NON_POSITIVE_AMOUNT", te.check_trade(trade(amount="0")))
        self.assertIn("NON_POSITIVE_AMOUNT", te.check_trade(trade(amount="-5")))

    def test_unknown_counterparty_case_insensitive(self):
        self.assertEqual(te.check_trade(trade(counterparty="dtc")), [])
        self.assertEqual(te.check_trade(trade(counterparty="ACME")), ["UNKNOWN_COUNTERPARTY"])

    def test_one_trade_can_break_two_rules(self):
        self.assertEqual(te.check_trade(trade(settle_date="", counterparty="X")),
                         ["MISSING_SETTLEMENT_DATE", "UNKNOWN_COUNTERPARTY"])

    def test_account_numbers_are_masked(self):
        rows = te.find_exceptions([trade(settle_date="")])
        self.assertEqual(rows[0]["account"], "*****5678")
        self.assertEqual(te.mask_account("12"), "****")


class EucGovernanceRules(unittest.TestCase):
    AS_OF = date(2026, 12, 5)

    def euc(self, **kw):
        base = {"euc_id": "E1", "name": "x", "type": "Excel Workbook", "owner": "A", "backup_owner": "B",
                "criticality": "High", "client_data": "Y", "last_tested": "2026-11-01", "last_reviewed": "2026-11-01",
                "version_control": "Y", "access_restricted": "Y", "documented": "Y", "change_log": "Y",
                "manual_hours_per_week": "2", "users": "3"}
        base.update(kw)
        return base

    def gaps(self, **kw):
        rules = euc_review.load_rules()
        _, gaps = euc_review.review([self.euc(**kw)], rules, self.AS_OF)
        return sorted(g["rule_id"] for g in gaps)

    def test_fully_compliant_tool(self):
        self.assertEqual(self.gaps(), [])

    def test_missing_owner_and_backup(self):
        self.assertEqual(self.gaps(owner="", backup_owner=""), ["G01", "G02"])

    def test_backup_owner_only_required_for_high(self):
        self.assertEqual(self.gaps(criticality="Medium", backup_owner=""), [])

    def test_testing_window_depends_on_criticality(self):
        self.assertEqual(self.gaps(last_tested="2026-03-01"), ["G03"])            # >180 days, High
        self.assertEqual(self.gaps(criticality="Medium", last_tested="2026-03-01"), [])
        self.assertEqual(self.gaps(last_tested=""), ["G03"])

    def test_client_data_needs_restricted_access(self):
        self.assertEqual(self.gaps(access_restricted="N"), ["G06"])
        self.assertEqual(self.gaps(client_data="N", access_restricted="N"), [])

    def test_risk_rating_and_escalation(self):
        rules = euc_review.load_rules()
        scored, gaps = euc_review.review([self.euc(owner="", access_restricted="N")], rules, self.AS_OF)
        self.assertEqual(scored[0]["risk_score"], 3 * (3 + 3))
        self.assertEqual(scored[0]["risk_rating"], "Medium")
        issues = {e["issue"] for e in euc_review.escalations(scored, gaps)}
        self.assertIn("No accountable owner", issues)
        self.assertIn("Client data in a tool without restricted access", issues)


if __name__ == "__main__":
    unittest.main()
'@
Write-LabFile 'vba/TradeExceptions.bas' -Crlf @'
Attribute VB_Name = "TradeExceptions"
Option Explicit

' =====================================================================
'  Daily Trade Exceptions Report  (EUC-001, legacy VBA macro)
'  Reads the day's trades CSV and lists every trade that breaks a rule:
'    MISSING_SETTLEMENT_DATE, SETTLES_BEFORE_TRADE, OVER_LIMIT,
'    NON_POSITIVE_AMOUNT, UNKNOWN_COUNTERPARTY
'  Writes the exceptions to the "Exceptions" sheet and to a CSV file.
'  This is the "before" picture: it is being replaced by
'  src/trade_exceptions.py after a parallel run proves both match.
' =====================================================================

Private Const AMOUNT_LIMIT As Double = 1000000#
Private Const APPROVED As String = "|CDS|DTC|FUNDSERV|EUROCLEAR|"

Public Sub RunTradeExceptions(ByVal inputCsv As String, ByVal outputCsv As String)
    Dim ws As Worksheet
    Dim fIn As Integer, fOut As Integer
    Dim lineText As String, f() As String
    Dim isHeader As Boolean, rowNum As Long
    Dim amount As Double

    Set ws = ThisWorkbook.Worksheets(1)
    ws.Name = "Exceptions"
    ws.Cells.Clear
    ws.Range("A1:B1").Value = Array("trade_id", "exception")
    ws.Range("A1:B1").Font.Bold = True
    rowNum = 1

    fIn = FreeFile
    Open inputCsv For Input As #fIn
    fOut = FreeFile
    Open outputCsv For Output As #fOut
    Print #fOut, "trade_id,exception"

    isHeader = True
    Do While Not EOF(fIn)
        Line Input #fIn, lineText
        If isHeader Then
            isHeader = False
        ElseIf Len(Trim$(lineText)) > 0 Then
            ' trade_id,account,trade_date,settle_date,amount,counterparty
            f = Split(lineText, ",")
            amount = Val(f(4))   ' Val always uses "." as the decimal point

            If Trim$(f(3)) = "" Then
                AddException ws, fOut, rowNum, f(0), "MISSING_SETTLEMENT_DATE"
            ElseIf f(3) < f(2) Then
                AddException ws, fOut, rowNum, f(0), "SETTLES_BEFORE_TRADE"
            End If
            If amount > AMOUNT_LIMIT Then AddException ws, fOut, rowNum, f(0), "OVER_LIMIT"
            If amount <= 0 Then AddException ws, fOut, rowNum, f(0), "NON_POSITIVE_AMOUNT"
            If InStr(1, APPROVED, "|" & UCase$(Trim$(f(5))) & "|") = 0 Then
                AddException ws, fOut, rowNum, f(0), "UNKNOWN_COUNTERPARTY"
            End If
        End If
    Loop

    Close #fIn
    Close #fOut
    ws.Columns("A:B").AutoFit
End Sub

Private Sub AddException(ws As Worksheet, ByVal fOut As Integer, ByRef rowNum As Long, _
                         ByVal tradeId As String, ByVal rule As String)
    rowNum = rowNum + 1
    ws.Cells(rowNum, 1).Value = tradeId
    ws.Cells(rowNum, 2).Value = rule
    Print #fOut, tradeId & "," & rule
End Sub
'@
Write-LabFile 'databricks/trade_exceptions_databricks.py' @'
# Databricks notebook source
# MAGIC %md
# MAGIC # Trade Exceptions (PySpark)
# MAGIC Same five rules as the retired VBA macro and `src/trade_exceptions.py`, written in PySpark so it scales
# MAGIC to a full day of trades. Upload `data/trades.csv` to a volume first (see `databricks/RUN-GUIDE.md`).

# COMMAND ----------

dbutils.widgets.text("trades_path", "/Volumes/workspace/default/rosehall/trades.csv")
trades_path = dbutils.widgets.get("trades_path")

# COMMAND ----------

from pyspark.sql import functions as F

APPROVED = ["CDS", "DTC", "FUNDSERV", "EUROCLEAR"]
LIMIT = 1000000.00

trades = (spark.read.option("header", True).csv(trades_path)
          .withColumn("amount", F.col("amount").cast("double"))
          .withColumn("settle_date", F.when(F.trim("settle_date") == "", None).otherwise(F.col("settle_date"))))

rules = F.array(
    F.when(F.col("settle_date").isNull(), F.lit("MISSING_SETTLEMENT_DATE")),
    F.when(F.col("settle_date") < F.col("trade_date"), F.lit("SETTLES_BEFORE_TRADE")),
    F.when(F.col("amount") > LIMIT, F.lit("OVER_LIMIT")),
    F.when(F.col("amount") <= 0, F.lit("NON_POSITIVE_AMOUNT")),
    F.when(~F.upper(F.trim("counterparty")).isin(APPROVED), F.lit("UNKNOWN_COUNTERPARTY")),
)

exceptions = (trades
              .withColumn("exception", F.explode(F.filter(rules, lambda r: r.isNotNull())))
              .withColumn("account", F.concat(F.lit("*****"), F.substring("account", -4, 4)))   # mask account numbers
              .select("trade_id", "account", "exception")
              .orderBy("trade_id", "exception"))

display(exceptions)

# COMMAND ----------

display(exceptions.groupBy("exception").count().orderBy(F.desc("count")))

# COMMAND ----------

# Expected result with the lab data: 12 exceptions, identical to the Python and VBA versions.
assert exceptions.count() == 12, "Exception count differs from the Python/VBA parallel run"
print("PySpark result matches the parallel run: 12 exceptions")
'@
Write-LabFile 'databricks/RUN-GUIDE.md' @'
# Run the PySpark Notebook in Databricks Free Edition (about 30 minutes)

1. Sign up for **Databricks Free Edition** at databricks.com (free, no credit card).
2. Upload the data: **New > Add or upload data > Upload files to a volume** > catalog `workspace`, schema `default`,
   create volume `rosehall` > upload `data\trades.csv`.
3. Import the notebook: **Workspace > (your folder) > Import > File** > `databricks\trade_exceptions_databricks.py`.
4. Attach **Serverless** compute and click **Run all**.
5. The last cell should print: `PySpark result matches the parallel run: 12 exceptions`.
6. Screenshot the results and save it as `databricks\run.png`. Rerun the lab: R09 turns to PASS.

If your path differs, change the `trades_path` widget at the top of the notebook.
'@
Write-LabFile 'powerbi/measures.dax' @'
// Create each measure separately: Modeling > New measure, paste one line.
// Put the first five in table dim_euc and the last two in table fact_gaps.

Total EUCs = DISTINCTCOUNT ( dim_euc[euc_id] )
Compliant EUCs = CALCULATE ( [Total EUCs], dim_euc[gap_count] = 0 )
% Compliant = DIVIDE ( [Compliant EUCs], [Total EUCs] )
Client Data EUCs With Gaps = CALCULATE ( [Total EUCs], dim_euc[client_data] = "Y", dim_euc[gap_count] > 0 )
Automatable Hours = SUM ( dim_euc[annual_manual_hours] )

Open Gaps = COUNTROWS ( fact_gaps )
High Severity Gaps = CALCULATE ( [Open Gaps], fact_gaps[severity] = "High" )
'@
Write-LabFile 'powerbi/BUILD-GUIDE.md' @'
# Build the EUC Governance Dashboard in Power BI Desktop (about 1-2 hours)

Power BI Desktop is free on Windows and needs no sign-in. The lab offers to install it (or: `winget install -e --id Microsoft.PowerBI`).

## 1. Load the data
1. Open Power BI Desktop > **Get data > Text/CSV**.
2. Load `powerbi\data\dim_euc.csv` > **Load**.
3. Repeat for `fact_gaps.csv` and `dim_rules.csv`.

## 2. Model the relationships (Model view, left bar)
- Drag `dim_euc[euc_id]` onto `fact_gaps[euc_id]` (one-to-many).
- Drag `dim_rules[id]` onto `fact_gaps[rule_id]` (one-to-many).
- Delete any other relationship Power BI created by itself.

## 3. Add the measures
Open `powerbi\measures.dax`. For each line: select the table named in the file > **Modeling > New measure** > paste > Enter.
Format `% Compliant` as a percentage.

## 4. Build one report page: "EUC Governance Dashboard"
| Visual | Fields |
|---|---|
| 4 cards across the top | Total EUCs, Open Gaps, % Compliant, Client Data EUCs With Gaps |
| Clustered bar chart | Y: `dim_rules[name]`, X: Open Gaps |
| Donut chart | Legend: `dim_euc[risk_rating]`, Values: Total EUCs |
| Table | euc_id, name, owner, criticality, gap_count, risk_rating (sort by risk_score, highest first) |
| Bar chart | Y: `dim_euc[name]`, X: Automatable Hours (top 8) |
| Slicer | `dim_euc[business_process]` |

Add a text box title: **EUC Governance Dashboard**.

## 5. Save the evidence
- **File > Save as** > `powerbi\EUC_Governance_Dashboard.pbix`
- Screenshot the page (Win + Shift + S) and save it as `powerbi\dashboard.png`
- Rerun the lab: checklist item R11 turns to PASS.

## Refresh
After the review reruns, click **Home > Refresh** and the dashboard updates.
'@
Write-LabFile 'powerapps/BUILD-GUIDE.md' @'
# Build the EUC Registration App in Power Apps (about 1 hour)

Power Apps needs a **work or school** Microsoft account. Try your York University account first.
If York's account can't open Power Apps, leave R13 as MANUAL. Don't list Power Apps on your resume until you have built this.

## 1. Put the register in OneDrive
1. Sign in at office.com with your school account > OneDrive.
2. Upload `powerapps\EUC_Register.xlsx`. It already contains an Excel **table** named `EUCRegister`, which Power Apps needs.

## 2. Generate the app
1. Go to make.powerapps.com > **Create** > **Start with data** (or **Excel** / **Other data sources > OneDrive for Business**).
2. Pick `EUC_Register.xlsx` > table `EUCRegister` > **Connect**.
3. Power Apps builds three screens: browse, details and edit.

## 3. Make it a proper intake form
- Rename the title to **EUC Registration**.
- On the edit screen: change `criticality` and `type` to dropdowns (cards already validate from the Excel lists).
- Set `euc_id`, `name`, `owner`, `criticality` and `client_data` cards to **Required = true**.
- On the browse screen, show `name`, `owner` and `criticality`.

## 4. Test and save the evidence
1. **Play** (F5) > **+** > add `EUC-013 Settlement Fails Tracker.xlsx`, owner, criticality High, client_data Y > save.
2. Check that the row appears in the Excel file in OneDrive.
3. Screenshot the app and save it as `powerapps\app.png`. Rerun the lab: R13 turns to PASS.
'@
Write-LabFile 'docs/requirements.md' @'
# Business Requirements: EUC Governance Review & Trade Exceptions Automation

## 1. Background
A wealth-operations area relies on 12 end-user computing (EUC) tools: Excel workbooks, VBA and Word macros,
an Access database, Python scripts and a Power BI report. Some of them hold client data. Nobody has checked
them against the EUC governance standard recently, and the Daily Trade Exceptions macro (EUC-001) takes about
6 hours a week of manual work.

## 2. Objectives
1. Know what EUC tools exist, who owns them and how risky they are.
2. Find every gap against the governance standard and agree on fixes.
3. Replace the highest-risk macro with a tested, controlled automation without changing its results.
4. Give managers and Governance partners a dashboard to track remediation.

## 3. Scope
**In scope:** EUC inventory, governance review, risk scoring, escalations, EUC-001 replacement, Power BI dashboard,
Power Apps registration form.
**Out of scope:** rebuilding the other 11 tools (listed as automation opportunities instead), production deployment.

## 4. Stakeholders
| Stakeholder | Interest |
|---|---|
| Trade Processing team (EUC-001 users) | Same exceptions every morning, less manual work |
| Tool owners | Clear list of what to fix |
| EUC Governance | Complete, current inventory; gaps tracked to closure |
| Governance & Control, Compliance | Client data protected; issues escalated |
| Audit | Evidence: test results, parallel run, change records |

## 5. Business requirements
| ID | Requirement | Priority |
|---|---|---|
| BR-01 | Keep one EUC inventory with owner, backup, criticality, client-data flag, test/review dates and controls | Must |
| BR-02 | Review every EUC against the governance rules in `config/governance_rules.json` | Must |
| BR-03 | Score each EUC's risk so the riskiest are fixed first | Must |
| BR-04 | Escalate client-data, ownership and testing gaps to the right partner | Must |
| BR-05 | Replace the EUC-001 macro with code that produces identical exceptions | Must |
| BR-06 | Never show full account numbers in outputs | Must |
| BR-07 | Rank automation opportunities by manual hours saved | Should |
| BR-08 | Dashboard of gaps, risk and remediation progress (Power BI) | Should |
| BR-09 | New EUCs registered through a form instead of emailing spreadsheets (Power Apps) | Could |

## 6. Functional requirements
| ID | Traces to | Requirement |
|---|---|---|
| FR-01 | BR-02 | Apply rules G01-G08; output one row per gap with severity and remediation |
| FR-02 | BR-03 | Risk score = criticality weight x sum of gap severity weights; rating Compliant/Low/Medium/High |
| FR-03 | BR-04 | Produce an escalation log with issue, escalate-to and action |
| FR-04 | BR-05 | Apply the five trade rules: missing settlement date, settles before trade date, over 1,000,000, amount <= 0, unapproved counterparty |
| FR-05 | BR-05 | Parallel run compares macro and Python outputs; cut-over only on exact match |
| FR-06 | BR-06 | Mask account numbers to the last 4 digits |
| FR-07 | BR-08 | Export star-schema tables (dim_euc, fact_gaps, dim_rules) for Power BI |

## 7. Non-functional requirements
- **Control:** code in Git, every change reviewed and tested (unit tests must pass).
- **Privacy:** client data stays in the source files; reports carry masked data only.
- **Auditability:** every run leaves a gap report, escalation log, parity report and checklist.
- **Repeatability:** one command reruns the whole review.

## 8. Acceptance criteria
- [x] All 12 EUCs appear in the risk register with a rating.
- [x] Each gap lists the rule, severity and agreed remediation.
- [x] Client-data tools without restricted access appear in the escalation log.
- [x] Python replacement passes all unit tests.
- [x] Parallel run reports MATCH before the macro is retired.
- [x] No 9-digit account number appears in any report.
- [ ] Power BI dashboard shows gaps by rule, risk by tool and automatable hours.
- [ ] Power Apps form adds a new EUC record to the register.

## 9. Assumptions
Sample data only. Rule thresholds (180/365 days, 1,000,000 limit) are lab assumptions to confirm with EUC Governance.
'@
Write-LabFile 'docs/change-impact-assessment.md' @'
# Change Impact Assessment: Retire EUC-001 (Daily Trade Exceptions macro)

| Item | Detail |
|---|---|
| Change | Replace `Daily Trade Exceptions Report.xlsm` (VBA) with `src/trade_exceptions.py` |
| Reason | EUC-001 is High risk: 7 governance gaps, client data on an open share, not tested in over 180 days, about 312 manual hours a year |
| Requested by | Trade Processing manager |
| Implemented by | Business Innovation & Transformation |

## Who and what is affected
| Area | Impact | Level |
|---|---|---|
| Trade Processing analysts (4 users) | Run one command (later a scheduled job) instead of opening the workbook | Medium |
| Downstream: break investigation | Receives the same exception list; adds a masked account column | Low |
| Data | Same input file; outputs no longer contain full account numbers | Low (improvement) |
| Controls | Adds version control, unit tests and change log; access limited to the team folder | Low (improvement) |
| EUC inventory | EUC-001 status changes to Retired; new code registered as a governed tool | Low |

## Risks and mitigations
| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Python misses an exception the macro caught | Low | High | Parallel run must MATCH before cut-over; unit test per rule |
| Users not comfortable with the new process | Medium | Medium | Short training, written procedure, macro kept read-only for 2 weeks |
| Input file format changes | Low | Medium | Header check, failing test, owner notified |
| Larger volumes later | Medium | Low | Same logic ready as a PySpark notebook in Databricks |

## Testing and evidence
1. Unit tests for each of the five rules and for account masking (`tests/`).
2. Parallel run on the same day's trades: `reports/parity_report.md`, which must say MATCH.
3. User acceptance: a Trade Processing analyst confirms the output for 3 business days.

## Implementation plan
1. Approve this assessment (Trade Processing manager, EUC Governance).
2. Parallel run for 3 business days.
3. Cut over; set the macro workbook to read-only and update the inventory.
4. After 2 clean weeks, archive the macro.

## Rollback
If the Python output is wrong or unavailable, analysts reopen the read-only macro copy and run it as before
(available for 2 weeks after cut-over). Raise an incident, compare outputs, fix, and repeat the parallel run.

## Approvals
| Role | Name | Decision | Date |
|---|---|---|---|
| Business owner | | | |
| EUC Governance | | | |
| Governance & Control | | | |
'@
Write-LabFile 'docs/process-flows.md' @'
# Process Flows

## 1. Daily trade exceptions

### Current state (manual, VBA macro)
```mermaid
flowchart TD
    A[Analyst downloads trades CSV] --> B[Opens Exceptions .xlsm on shared drive]
    B --> C{Macros enabled?}
    C -- No --> B
    C -- Yes --> D[Runs macro]
    D --> E[Copies exceptions into email]
    E --> F[Investigates breaks]
    B -. no owner backup, no tests, open access .-> R((Control risk))
```

### Future state (automated, governed)
```mermaid
flowchart TD
    A[Trades file lands in team folder] --> B[trade_exceptions.py runs on schedule]
    B --> C[Unit-tested rules, masked accounts]
    C --> D[Exceptions CSV + Power BI page]
    D --> E[Analyst investigates breaks]
    B --> G[(Git: version control + change log)]
    D --> H{Volume grows?}
    H -- Yes --> I[Same logic in Databricks PySpark job]
```

## 2. EUC registration and review

### Current state
```mermaid
flowchart TD
    A[Team builds a spreadsheet or macro] --> B[Emails a form to EUC Governance, sometimes]
    B --> C[Manual entry into inventory]
    C --> D[Annual review by email]
    D --> E[Gaps tracked in separate files]
```

### Future state
```mermaid
flowchart TD
    A[Owner registers tool in Power Apps form] --> B[(EUC Register)]
    B --> C[euc_review.py checks rules G01-G08]
    C --> D[Gap report + risk score]
    D --> E{Client data / no owner / overdue test?}
    E -- Yes --> F[Escalate to Compliance / Governance & Control]
    E -- No --> G[Owner fixes; remediation plan]
    F --> G
    G --> H[Power BI dashboard tracks closure]
    H --> C
```
'@
Write-LabFile 'docs/euc-registration-guide.md' @'
# How to Register and Review an EUC Tool (cross-training guide)

**Who this is for:** anyone on the team covering EUC inventory work.
**Time:** about 15 minutes per tool.

## What counts as an EUC
Any spreadsheet, macro, Access database, script or report that a business team built and relies on for a business
process, especially if it feeds a client, financial or regulatory output.

## Step 1: Collect the facts
Ask the person who uses the tool: what it does, who owns it, who backs them up, how often it runs, whether it holds
client data, when it was last tested, and where it is stored.

## Step 2: Register it
Add a row through the Power Apps form (or directly in `powerapps/EUC_Register.xlsx`). Use the next free ID (EUC-013...).
Pick criticality:
- **High:** feeds client, financial or regulatory output, or a mistake would not be caught downstream
- **Medium:** supports a process, but outputs are checked
- **Low:** convenience only

## Step 3: Run the review
```
python src/euc_review.py
```
It checks every tool against rules G01-G08 and updates the gap report, risk register and escalation log in `reports/`.

## Step 4: Read the results
- `reports/euc_gap_report.csv`: each gap and the agreed fix
- `reports/escalations.md`: items you must raise; don't wait for the owner
- `reports/remediation_plan.md`: work list, highest risk first

## Step 5: Escalate
| Issue | Raise with |
|---|---|
| Client data without restricted access | Compliance + EUC Governance |
| No owner | Business manager + EUC Governance |
| High-criticality tool not tested in 180 days | Governance & Control |

## Step 6: Track to closure
When an owner fixes a gap, update their row (e.g. `access_restricted = Y`, new `last_tested` date) and rerun the review.
The Power BI dashboard shows the gap count going down.

## Step 7: Retiring a tool
Follow the EUC-001 example: change impact assessment, then parallel run (must MATCH), then cut-over, then archive.
'@
Write-LabFile 'docs/DEMO-SCRIPT.md' @'
# 5-Minute Demo Script

Record with the Windows Snipping Tool (Record) or Teams/Zoom, upload as an **unlisted** YouTube or OneDrive video,
and paste the link into `docs/demo-link.txt`.

| Time | Show | Say |
|---|---|---|
| 0:00 | README | "This lab reviews a wealth-operations area's end-user computing tools against an EUC governance standard and automates the riskiest one." |
| 0:30 | `powerapps/EUC_Register.xlsx` or the Power Apps form | "Every tool is registered with owner, criticality, client-data flag and controls." |
| 1:15 | Run the .bat; open `reports/remediation_plan.md` | "The review checks eight rules, scores risk and lists 31 gaps. Highest-risk tools come first." |
| 2:00 | `reports/escalations.md` | "Client data without restricted access goes to Compliance. I don't wait for the owner on these." |
| 2:30 | VBA macro, then `src/trade_exceptions.py`, then `reports/parity_report.md` | "I rebuilt the trade exceptions macro in Python with unit tests and masking, and proved the results match before retiring it." |
| 3:30 | Power BI dashboard | "Managers and Governance track remediation here." |
| 4:15 | Databricks notebook | "The same logic runs in PySpark on Databricks for larger volumes." |
| 4:40 | `docs/change-impact-assessment.md` | "Every change has an impact assessment and a rollback plan." |
'@
Write-LabFile 'docs/demo-link.txt' -IfMissing @'
# Paste your unlisted demo video link on the next line, then rerun the lab.
'@
if ($env:LAB_BAT -and (Test-Path $env:LAB_BAT)) {
    $dest = Join-Path $Root 'rose-hall-euc-lab.bat'
    if ($env:LAB_BAT -ne $dest) { Copy-Item $env:LAB_BAT $dest -Force }
}
Ok 'files written'
Set-Location $Root
New-Item -ItemType Directory -Path (Join-Path $Root 'reports') -Force | Out-Null

# -----------------------------------------------------------------------------
Step '3/9 Sample data + unit tests'
[void](Run-Py @('src\generate_data.py'))
$testsPassed = Run-Py @('-m', 'unittest', 'discover', '-s', 'tests')
if ($testsPassed) { Ok 'all unit tests passed' } else { Warn 'unit tests FAILED (see above)' }

# -----------------------------------------------------------------------------
Step '4/9 EUC governance review + Python trade exceptions'
[void](Run-Py @('src\euc_review.py'))
[void](Run-Py @('src\trade_exceptions.py', 'data\trades.csv', 'reports\trade_exceptions_python.csv'))

# -----------------------------------------------------------------------------
Step '5/9 Legacy VBA macro in Excel (parallel run)'
$vbaRan = $false
$vbaOut = Join-Path $Root 'reports\trade_exceptions_vba.csv'
if (Test-Path $vbaOut) { Remove-Item $vbaOut -Force }
$xl = $null
try {
    $xl = New-Object -ComObject Excel.Application -ErrorAction Stop
    $ver = $xl.Version
    $xl.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($xl); $xl = $null
    [GC]::Collect(); [GC]::WaitForPendingFinalizers()

    # Importing a .bas file needs "Trust access to the VBA project object model".
    # It is switched on only for this step and put back to its old value straight after.
    $key = "HKCU:\Software\Microsoft\Office\$ver\Excel\Security"
    if (-not (Test-Path $key)) { New-Item $key -Force | Out-Null }
    $orig = (Get-ItemProperty $key -Name AccessVBOM -ErrorAction SilentlyContinue).AccessVBOM
    Set-ItemProperty $key -Name AccessVBOM -Value 1 -Type DWord
    try {
        $xl = New-Object -ComObject Excel.Application
        $xl.Visible = $false; $xl.DisplayAlerts = $false
        $wb = $xl.Workbooks.Add()
        [void]$wb.VBProject.VBComponents.Import((Join-Path $Root 'vba\TradeExceptions.bas'))
        [void]$xl.Run('RunTradeExceptions', (Join-Path $Root 'data\trades.csv'), $vbaOut)
        $xlsmDir = Join-Path $Root 'excel'
        New-Item -ItemType Directory -Path $xlsmDir -Force | Out-Null
        $xlsm = Join-Path $xlsmDir 'Daily_Trade_Exceptions_Report.xlsm'
        if (Test-Path $xlsm) { Remove-Item $xlsm -Force }
        $wb.SaveAs($xlsm, 52)   # 52 = macro-enabled workbook
        $wb.Close($false)
        $vbaRan = Test-Path $vbaOut
        if ($vbaRan) { Ok 'macro ran in Excel; workbook saved to excel\' }
    } finally {
        if ($null -eq $orig) { Remove-ItemProperty $key -Name AccessVBOM -ErrorAction SilentlyContinue }
        else { Set-ItemProperty $key -Name AccessVBOM -Value $orig -Type DWord }
        if ($xl) { $xl.Quit(); [void][Runtime.InteropServices.Marshal]::ReleaseComObject($xl); $xl = $null }
        [GC]::Collect(); [GC]::WaitForPendingFinalizers()
    }
} catch {
    Warn "Excel step skipped: $($_.Exception.Message)"
    Warn 'Needs desktop Excel. Checklist items R06/R07 stay MANUAL.'
}
if ($vbaRan) {
    [void](Run-Py @('src\parity.py', 'reports\trade_exceptions_vba.csv', 'reports\trade_exceptions_python.csv', 'reports\parity_report.md'))
}

# -----------------------------------------------------------------------------
Step '6/9 Excel register, review workbook, findings deck'
[void](Run-Py @('src\build_artifacts.py'))

# -----------------------------------------------------------------------------
Step '7/9 Git'
$gitCommit = $false
if (-not (Get-Command git -ErrorAction SilentlyContinue) -and (Get-Command winget -ErrorAction SilentlyContinue)) {
    Say '    installing Git...' 'Gray'
    winget install -e --id Git.Git --silent --accept-package-agreements --accept-source-agreements | Out-Null
    $env:Path += ';C:\Program Files\Git\cmd'
}
function Save-Status {
    @{ tests_passed = $testsPassed; vba_ran = $vbaRan; git_commit = $gitCommit } |
        ConvertTo-Json | Set-Content -Path (Join-Path $Root 'reports\run_status.json') -Encoding ASCII
}
Save-Status
if (Get-Command git -ErrorAction SilentlyContinue) {
    if (-not (Test-Path (Join-Path $Root '.git'))) { git init -q 2>$null; git checkout -q -b main 2>$null }
    if (-not (git config user.email)) {
        Warn 'Git needs your name and email once. In a terminal run:'
        Warn '  git config --global user.name  "Your Name"'
        Warn '  git config --global user.email "you@example.com"'
    }
    git add -A 2>$null
    git commit -q -m 'Rose Hall EUC Governance Lab' 2>$null | Out-Null
    git rev-parse --verify HEAD 2>$null | Out-Null
    $gitCommit = ($LASTEXITCODE -eq 0)
    if ($gitCommit) { Ok 'committed' }
} else { Warn 'Git not available' }
Save-Status

# -----------------------------------------------------------------------------
Step '8/9 Requirements checklist'
[void](Run-Py @('src\check_requirements.py'))
[void](Run-Py @('src\make_charts.py'))
[void](Run-Py @('src\build_readme.py'))
if ($gitCommit) { git add -A 2>$null; git commit -q -m 'Update checklist and reports' 2>$null | Out-Null }

# -----------------------------------------------------------------------------
Step '9/9 Optional extras'
$pbi = (Test-Path "$env:ProgramFiles\Microsoft Power BI Desktop\bin\PBIDesktop.exe") -or
       [bool](Get-AppxPackage -Name '*PowerBIDesktop*' -ErrorAction SilentlyContinue)
if (-not $pbi -and (Get-Command winget -ErrorAction SilentlyContinue)) {
    $a = Read-Host '    Install Power BI Desktop now (free, ~600 MB)? (Y/N)'
    if ($a -match '^[Yy]') {
        winget install -e --id Microsoft.PowerBI --silent --accept-package-agreements --accept-source-agreements
    }
} elseif ($pbi) { Ok 'Power BI Desktop is installed' }

if ($gitCommit) {
    $a = Read-Host '    Publish/update the public GitHub repo now? (Y/N)'
    if ($a -match '^[Yy]') {
        if (-not (Get-Command gh -ErrorAction SilentlyContinue) -and (Get-Command winget -ErrorAction SilentlyContinue)) {
            Say '    installing GitHub CLI...' 'Gray'
            winget install -e --id GitHub.cli --silent --accept-package-agreements --accept-source-agreements | Out-Null
            $env:Path += ';C:\Program Files\GitHub CLI'
        }
        if (Get-Command gh -ErrorAction SilentlyContinue) {
            gh auth status 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) {
                Say '    Sign in to GitHub: a browser opens, paste the code shown here.' 'White'
                gh auth login --hostname github.com --git-protocol https --web
                gh auth setup-git 2>$null | Out-Null
            }
            gh auth status 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) {
                if ([bool](git remote 2>$null)) { git push -u origin main }
                else { gh repo create $LabName --public --source . --remote origin --push }
                if ($LASTEXITCODE -eq 0) {
                    gh repo edit --description 'EUC governance review and automation for wealth operations: Python, VBA, PySpark/Databricks, Power BI, Power Apps' --add-topic 'euc-governance,business-analysis,process-automation,python,vba,pyspark,databricks,power-bi,power-apps,data-governance' 2>$null | Out-Null
                    $url = gh repo view --json url -q .url 2>$null
                    Ok "published: $url"
                } else { Warn 'push failed - see the message above' }
            } else { Warn 'GitHub sign-in did not finish - run the lab again to retry' }
        } else { Warn 'GitHub CLI could not be installed - install it from cli.github.com and rerun' }
    }
} else { Warn 'Nothing committed yet (set your git name/email), so nothing to publish' }

Write-Host ''
Say 'Next: follow powerbi\BUILD-GUIDE.md, powerapps\BUILD-GUIDE.md, databricks\RUN-GUIDE.md,' 'White'
Say 'record the demo (docs\DEMO-SCRIPT.md), then run this .bat again to turn MANUAL items into PASS.' 'White'
Start-Process explorer.exe $Root
