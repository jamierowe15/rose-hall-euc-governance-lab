# Rose Hall EUC Governance Lab

Business analysis, automation and governance for end-user computing (EUC) in a wealth-operations setting.

The lab takes 12 EUC tools (Excel workbooks, VBA and Word macros, an Access database, Python scripts and a Power BI report)
and:
1. **Reviews them against an EUC governance standard** (8 rules: ownership, testing, review, version control,
   access to client data, documentation, change logs), scores risk, and produces a remediation plan and escalation log.
2. **Retires the riskiest macro:** the VBA "Daily Trade Exceptions Report" is rebuilt in Python with unit tests and masked
   account numbers. A **parallel run** against the real macro in Excel proves both give identical results before cut-over.
3. **Scales it:** the same logic as a **PySpark notebook for Databricks**.
4. **Reports it:** star-schema data and DAX measures for a **Power BI** dashboard, plus an Excel register that a
   **Power Apps** intake form is built on.
5. **Documents it:** business requirements, current and future process flows, a change impact assessment,
   a cross-training guide and a findings deck for Governance, Compliance and Audit partners.

Companion to [Montego Bay Wealth Ops Automation Lab](https://github.com/jamierowe15/montego-bay-wealth-ops-lab).

## Run it
Double-click **`rose-hall-euc-lab.bat`** on Windows. It installs Python if needed, generates the data, runs the tests,
runs the macro in Excel (if Excel is installed), runs the review and the parallel run, builds the Office files,
commits to Git and prints a **requirements checklist** (`CHECKLIST.md`).

## Results (sample data)
| Measure | Result |
|---|---|
| EUC tools reviewed | 12 |
| Governance gaps found | 31 |
| Fully compliant tools | 4 |
| Escalations | 8 |
| Manual hours a year that could be automated | 2,080 |
| VBA vs Python parallel run | 12 exceptions each, MATCH |

## What's inside
| Folder | Contents |
|---|---|
| `src/` | `euc_review.py` (governance review), `trade_exceptions.py` (macro replacement), `parity.py`, `build_artifacts.py`, `check_requirements.py` |
| `tests/` | Unit tests for every trade rule, every governance rule, risk scoring and masking |
| `vba/` | The legacy macro (`TradeExceptions.bas`) |
| `excel/` | Macro workbook created and run by the lab |
| `config/` | `governance_rules.json`, the EUC standard |
| `reports/` | Gap report, risk register, remediation plan, escalations, automation opportunities, parity report, review workbook |
| `databricks/` | PySpark notebook + run guide |
| `powerbi/` | Star-schema CSVs, DAX measures, build guide |
| `powerapps/` | `EUC_Register.xlsx` (Excel table for Power Apps) + build guide |
| `docs/` | Requirements, process flows, change impact assessment, cross-training guide, demo script, findings deck |

## Skills shown
Business analysis and requirements, process improvement, Python, VBA, PySpark/Databricks, Power BI, Power Apps,
EUC governance, controls testing, data privacy, risk escalation, change management, technical documentation.
