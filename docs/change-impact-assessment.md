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
