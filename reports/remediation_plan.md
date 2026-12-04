# EUC Remediation Plan (as of 2026-12-04)

12 EUC tools reviewed against 8 governance rules: 31 gaps found, 4 tools fully compliant, 8 items escalated.

## Highest-risk tools first

| euc_id | name | criticality | gap_count | risk_score | risk_rating |
|---|---|---|---|---|---|
| EUC-001 | Daily Trade Exceptions Report.xlsm | High | 7 | 48 | High |
| EUC-010 | Transfer Rejects Tracker.accdb | High | 7 | 48 | High |
| EUC-006 | Onboarding KYC Checklist.xlsx | Medium | 6 | 30 | High |
| EUC-007 | Fee Accrual Calculator.xlsm | High | 4 | 27 | High |
| EUC-004 | Statement QA Checker.py | Medium | 3 | 14 | Medium |
| EUC-002 | Account Transfer Tracker.xlsx | High | 2 | 12 | Medium |
| EUC-005 | Mutual Fund NAV Variance.xlsx | High | 1 | 6 | Low |
| EUC-012 | Client Letter Mail Merge.docm | Low | 1 | 2 | Low |

## Gaps and agreed fixes

| euc_id | rule_id | rule | severity | remediation |
|---|---|---|---|---|
| EUC-001 | G02 | Backup owner for high-criticality tools | Medium | Name a trained backup owner |
| EUC-001 | G03 | Tested within policy window (180 days High, 365 days other) | High | Re-test and attach evidence to the inventory record |
| EUC-001 | G04 | Reviewed in the last 365 days | Medium | Owner completes annual attestation |
| EUC-001 | G05 | Version control for Medium/High tools | Medium | Store in Git or a versioned SharePoint library |
| EUC-001 | G06 | Access restricted when client data is present | High | Restrict to named users; remove shared-drive access |
| EUC-001 | G07 | Procedure documentation exists | Medium | Write a procedure with inputs, steps, outputs and controls |
| EUC-001 | G08 | Change log for high-criticality tools | Medium | Start a change log; changes approved before use |
| EUC-002 | G05 | Version control for Medium/High tools | Medium | Store in Git or a versioned SharePoint library |
| EUC-002 | G08 | Change log for high-criticality tools | Medium | Start a change log; changes approved before use |
| EUC-004 | G04 | Reviewed in the last 365 days | Medium | Owner completes annual attestation |
| EUC-004 | G06 | Access restricted when client data is present | High | Restrict to named users; remove shared-drive access |
| EUC-004 | G07 | Procedure documentation exists | Medium | Write a procedure with inputs, steps, outputs and controls |
| EUC-005 | G05 | Version control for Medium/High tools | Medium | Store in Git or a versioned SharePoint library |
| EUC-006 | G01 | Accountable owner assigned | High | Business manager assigns a named owner |
| EUC-006 | G03 | Tested within policy window (180 days High, 365 days other) | High | Re-test and attach evidence to the inventory record |
| EUC-006 | G04 | Reviewed in the last 365 days | Medium | Owner completes annual attestation |
| EUC-006 | G05 | Version control for Medium/High tools | Medium | Store in Git or a versioned SharePoint library |
| EUC-006 | G06 | Access restricted when client data is present | High | Restrict to named users; remove shared-drive access |
| EUC-006 | G07 | Procedure documentation exists | Medium | Write a procedure with inputs, steps, outputs and controls |
| EUC-007 | G03 | Tested within policy window (180 days High, 365 days other) | High | Re-test and attach evidence to the inventory record |
| EUC-007 | G05 | Version control for Medium/High tools | Medium | Store in Git or a versioned SharePoint library |
| EUC-007 | G07 | Procedure documentation exists | Medium | Write a procedure with inputs, steps, outputs and controls |
| EUC-007 | G08 | Change log for high-criticality tools | Medium | Start a change log; changes approved before use |
| EUC-010 | G02 | Backup owner for high-criticality tools | Medium | Name a trained backup owner |
| EUC-010 | G03 | Tested within policy window (180 days High, 365 days other) | High | Re-test and attach evidence to the inventory record |
| EUC-010 | G04 | Reviewed in the last 365 days | Medium | Owner completes annual attestation |
| EUC-010 | G05 | Version control for Medium/High tools | Medium | Store in Git or a versioned SharePoint library |
| EUC-010 | G06 | Access restricted when client data is present | High | Restrict to named users; remove shared-drive access |
| EUC-010 | G07 | Procedure documentation exists | Medium | Write a procedure with inputs, steps, outputs and controls |
| EUC-010 | G08 | Change log for high-criticality tools | Medium | Start a change log; changes approved before use |
| EUC-012 | G07 | Procedure documentation exists | Medium | Write a procedure with inputs, steps, outputs and controls |
