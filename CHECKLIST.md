# Requirements Checklist

| # | Requirement | Evidence | Result |
|---|---|---|---|
| R01 | Gather business requirements | `docs/requirements.md` | PASS |
| R02 | Assess impact of proposed changes | `docs/change-impact-assessment.md` | PASS |
| R03 | Identify automation opportunities | `reports/automation_opportunities.md` | PASS |
| R04 | Python automation | `src/euc_review.py, src/trade_exceptions.py` | PASS |
| R05 | Testing of automation (unit tests) | `tests/ (python -m unittest)` | PASS |
| R06 | VBA (legacy macro run in Excel) | `vba/TradeExceptions.bas, excel/*.xlsm` | PASS |
| R07 | Change + implementation: VBA retired with parallel-run proof | `reports/parity_report.md` | PASS |
| R08 | PySpark notebook for Databricks | `databricks/trade_exceptions_databricks.py` | PASS |
| R09 | Databricks run (screenshot in databricks/) | `databricks/RUN-GUIDE.md` | MANUAL |
| R10 | Power BI dataset prepared (star schema + DAX) | `powerbi/data, powerbi/measures.dax` | PASS |
| R11 | Power BI dashboard (.pbix in powerbi/) | `powerbi/BUILD-GUIDE.md` | MANUAL |
| R12 | Power Apps data source (Excel table) | `powerapps/EUC_Register.xlsx` | PASS |
| R13 | Power Apps intake app (screenshot in powerapps/) | `powerapps/BUILD-GUIDE.md` | MANUAL |
| R14 | Process flows (current and future state) | `docs/process-flows.md` | PASS |
| R15 | Maintain EUC inventory | `powerapps/EUC_Register.xlsx, reports/EUC_Governance_Review.xlsx` | PASS |
| R16 | Review tools against governance requirements, identify gaps | `reports/euc_gap_report.csv` | PASS |
| R17 | Help implement improvements (remediation plan) | `reports/remediation_plan.md` | PASS |
| R18 | Protect confidential information (no account numbers in outputs) | `reports/*` | PASS |
| R19 | Investigate issues and escalate | `reports/escalations.md` | PASS |
| R20 | Communicate to Governance, Compliance, Audit (presentation) | `docs/presentation/EUC_Governance_Review.pptx` | PASS |
| R21 | Share knowledge / cross-training guide | `docs/euc-registration-guide.md` | PASS |
| R22 | Recorded demo (link in docs/demo-link.txt) | `docs/DEMO-SCRIPT.md` | MANUAL |
| R23 | Version control (Git commit) | `.git` | PASS |

**PASS 19  |  MANUAL 4  |  FAIL 0**

MANUAL items need a sign-in (Databricks, Power BI, Power Apps) or a recording. Follow the guide in each folder, then run the lab again to turn them into PASS.
