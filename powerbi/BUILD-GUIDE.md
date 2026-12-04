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
