<a id="readme-top"></a>

<p align="center">
  <img src="docs/assets/banner.svg" alt="Rose Hall EUC Governance Lab" width="100%">
</p>

<p align="center">
  <a href="https://github.com/jamierowe15/rose-hall-euc-governance-lab/actions/workflows/ci.yml"><img src="https://github.com/jamierowe15/rose-hall-euc-governance-lab/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="src"><img src="https://img.shields.io/badge/Python-3.12-3776AB?logo=python&logoColor=white" alt="Python"></a>
  <a href="vba/TradeExceptions.bas"><img src="https://img.shields.io/badge/VBA-Excel-217346?logo=microsoftexcel&logoColor=white" alt="VBA"></a>
  <a href="databricks/trade_exceptions_databricks.py"><img src="https://img.shields.io/badge/PySpark-Databricks-FF3621?logo=databricks&logoColor=white" alt="PySpark"></a>
  <a href="powerbi/BUILD-GUIDE.md"><img src="https://img.shields.io/badge/Power%20BI-dashboard-F2C811?logo=powerbi&logoColor=black" alt="Power BI"></a>
  <a href="powerapps/BUILD-GUIDE.md"><img src="https://img.shields.io/badge/Power%20Apps-intake%20form-742774?logo=powerapps&logoColor=white" alt="Power Apps"></a>
  <a href="CHECKLIST.md"><img src="https://img.shields.io/badge/requirements-19%20PASS%20%7C%200%20FAIL-brightgreen" alt="Requirements checklist"></a>
  <a href="tests/test_lab.py"><img src="https://img.shields.io/badge/unit%20tests-14-2A9D8F" alt="Unit tests"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-green.svg" alt="MIT License"></a>
</p>

<p align="center">
  <a href="#-results"><b>Results</b></a> &nbsp;&middot;&nbsp;
  <a href="#-how-it-works"><b>How it works</b></a> &nbsp;&middot;&nbsp;
  <a href="#-retiring-a-risky-macro"><b>Macro to Python</b></a> &nbsp;&middot;&nbsp;
  <a href="#-quick-start"><b>Run it</b></a> &nbsp;&middot;&nbsp;
  <a href="docs/presentation/EUC_Governance_Review.pptx"><b>Findings deck</b></a>
</p>

> [!IMPORTANT]
> **The problem:** operations teams run on spreadsheets, macros and scripts that nobody owns, nobody tests and anyone can open,
> even when they hold client data. **This project finds them, measures the risk, escalates what can't wait,
> and replaces the worst one with tested, governed automation without changing a single result.**

---

<!-- polish:demo:start -->
<p align="center"><img src=".github/assets/terminal.svg" alt="Lab run: every check passing" width="85%"></p>
<p align="center"><sub>Real results from <a href="CHECKLIST.md"><code>CHECKLIST.md</code></a></sub></p>
<!-- polish:demo:end -->

## 📑 Contents
- [Overview](#-overview)
- [Results](#-results)
- [How it works](#-how-it-works)
- [Quick start](#-quick-start)
- [Governance standard](#-governance-standard)
- [Retiring a risky macro](#-retiring-a-risky-macro)
- [Screenshots](#-screenshots)
- [Skills demonstrated](#-skills-demonstrated)
- [Documentation](#-documentation)
- [Repository layout](#-repository-layout)
- [License](#-license)

## 🔹 Overview
Operations teams run on **end-user computing (EUC)** tools: Excel workbooks, VBA macros, Access databases and
scripts that business users build themselves. They save time, but they often have no owner, no testing and open
access to client data. This project works the way a business innovation team would:

1. **Inventory** 12 EUC tools in a wealth-operations setting (account transfers, trade processing, cash, fees, statements).
2. **Review** each one against an 8-rule EUC governance standard, **score risk** and **escalate** what needs Compliance or Governance & Control.
3. **Find automation opportunities** ranked by manual hours saved.
4. **Retire the riskiest macro:** rebuild it in **Python** with unit tests, prove identical results in a **parallel run** against the real **VBA** macro, and scale it in **PySpark on Databricks**.
5. **Report and register:** **Power BI** dashboard for remediation tracking and a **Power Apps** form for registering new tools.
6. **Document** requirements, process flows, change impact and a cross-training guide, plus a findings deck for partners.

## 📊 Results
| | |
|---|---|
| EUC tools reviewed | **12** |
| Governance gaps found | **31** |
| Tools fully compliant | **4** |
| Escalations raised | **8** |
| Manual hours a year that could be automated | **2,080** |
| VBA vs Python parallel run | 12 exceptions from each, **MATCH** |
| Requirements checklist | **19 PASS** / 4 MANUAL / 0 FAIL ([details](CHECKLIST.md)) |

<p align="center">
  <img src="docs/assets/risk_by_tool.svg" alt="Risk score by tool" width="49%">
  <img src="docs/assets/gaps_by_rule.svg" alt="Gaps by governance rule" width="49%">
</p>
<p align="center">
  <img src="docs/assets/hours_by_tool.svg" alt="Manual hours a year per tool" width="70%">
</p>

<details>
<summary><b>Sample: escalation log</b> (what goes to Compliance and Governance & Control)</summary>

| euc_id | name | issue | escalate_to | action |
|---|---|---|---|---|
| EUC-001 | Daily Trade Exceptions Report.xlsm | Client data in a tool without restricted access | Compliance + EUC Governance | Restrict access within 5 business days |
| EUC-001 | Daily Trade Exceptions Report.xlsm | High-criticality tool not tested in last 180 days | Governance & Control | Re-test and attach evidence |
| EUC-004 | Statement QA Checker.py | Client data in a tool without restricted access | Compliance + EUC Governance | Restrict access within 5 business days |
| EUC-006 | Onboarding KYC Checklist.xlsx | Client data in a tool without restricted access | Compliance + EUC Governance | Restrict access within 5 business days |

Full log: [`reports/escalations.md`](reports/escalations.md)
</details>

<details>
<summary><b>Sample: automation opportunities</b> (ranked by hours saved)</summary>

| euc_id | name | type | annual_manual_hours | risk_rating | recommended_solution |
|---|---|---|---|---|---|
| EUC-010 | Transfer Rejects Tracker.accdb | Access Database | 416 | High | Power Apps + Dataverse (or SQL table) with role-based access |
| EUC-006 | Onboarding KYC Checklist.xlsx | Excel Workbook | 364 | High | Power Apps form + SharePoint/Dataverse list, Power BI for reporting |
| EUC-001 | Daily Trade Exceptions Report.xlsm | VBA Macro | 312 | High | Python script in Git with unit tests (or Databricks job for large data) |
| EUC-002 | Account Transfer Tracker.xlsx | Excel Workbook | 260 | Medium | Power Apps form + SharePoint/Dataverse list, Power BI for reporting |

Full list: [`reports/automation_opportunities.md`](reports/automation_opportunities.md)
</details>

## ⚙️ How it works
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
    H --> J{Parallel run}
    I --> J
    J -->|MATCH| K[Cut over]
    I --> L[PySpark on<br/>Databricks]
```

## 🚀 Quick start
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

## 📐 Governance standard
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

## 🔹 Retiring a risky macro
`EUC-001 Daily Trade Exceptions Report.xlsm` scored highest: 7 gaps, client data on an open share and overdue testing.

| | Legacy VBA macro | Python replacement |
|---|:---:|:---:|
| Same exceptions found | baseline | :white_check_mark: proven by parallel run |
| Version control | :x: file on a shared drive | :white_check_mark: Git |
| Automated tests | :x: none | :white_check_mark: 14 unit tests |
| Account numbers masked | :x: | :white_check_mark: last 4 digits only |
| Change control | :x: edited in place | :white_check_mark: impact assessment + rollback |
| Scales to large volumes | :x: | :white_check_mark: PySpark on Databricks |

<details>
<summary><b>Parallel-run report</b></summary>

# Parallel Run: VBA macro vs Python replacement

- Exceptions found by the VBA macro: **12**
- Exceptions found by the Python replacement: **12**
- Result: **MATCH - safe to retire the macro**
</details>

| Step | Evidence |
|---|---|
| Legacy macro | [`vba/TradeExceptions.bas`](vba/TradeExceptions.bas), run in Excel by the lab |
| Python replacement | [`src/trade_exceptions.py`](src/trade_exceptions.py): same 5 rules, masked account numbers |
| Unit tests | [`tests/test_lab.py`](tests/test_lab.py) covers every rule and the masking |
| Parallel run | [`reports/parity_report.md`](reports/parity_report.md) |
| Scale-out | [`databricks/trade_exceptions_databricks.py`](databricks/trade_exceptions_databricks.py) (PySpark) |
| Change control | [`docs/change-impact-assessment.md`](docs/change-impact-assessment.md) with rollback plan |

## 🖼️ Screenshots
_Screenshots appear here automatically once added to `powerbi/`, `powerapps/` and `databricks/`._

## 🎯 Skills demonstrated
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

## 📚 Documentation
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

## 📁 Repository layout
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

## 📄 License
Released under the [MIT License](LICENSE). Copyright (c) 2026 Jamie Rowe.

<!-- polish:roadmap -->
## 🗺️ Roadmap

- [ ] Scheduled pipeline runs with alerts
- [ ] Dashboard of results and exceptions
- [ ] More data-quality rules

<!-- polish:footer:start -->
---

<p align="center">Built by <a href="https://github.com/jamierowe15">Jamie Rowe</a> · <a href="https://github.com/jamierowe15?tab=repositories">More projects</a> · <a href="#readme-top">Back to top ↑</a></p>
<!-- polish:footer:end -->
