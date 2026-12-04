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
