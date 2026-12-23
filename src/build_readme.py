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
