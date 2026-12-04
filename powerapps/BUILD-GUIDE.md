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
