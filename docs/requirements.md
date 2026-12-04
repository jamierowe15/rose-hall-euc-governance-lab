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
