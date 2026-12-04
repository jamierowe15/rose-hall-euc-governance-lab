"""Create the lab's sample data: an EUC inventory for a wealth-operations area and a day of trades."""
import csv
import os
import random
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")

INVENTORY_FIELDS = [
    "euc_id", "name", "type", "business_process", "owner", "backup_owner", "criticality",
    "client_data", "last_tested", "last_reviewed", "version_control", "access_restricted",
    "documented", "change_log", "manual_hours_per_week", "users",
]

INVENTORY = [
    ["EUC-001", "Daily Trade Exceptions Report.xlsm", "VBA Macro", "Trade processing", "A. Singh", "", "High", "Y", "2025-11-03", "2025-12-01", "N", "N", "N", "N", 6, 4],
    ["EUC-002", "Account Transfer Tracker.xlsx", "Excel Workbook", "Account transfers", "M. Chen", "R. Patel", "High", "Y", "2026-09-15", "2026-10-01", "N", "Y", "Y", "N", 5, 8],
    ["EUC-003", "Cash Reconciliation.xlsm", "VBA Macro", "Cash processing", "L. Brown", "K. Wong", "High", "Y", "2026-08-20", "2026-08-20", "Y", "Y", "Y", "Y", 3, 3],
    ["EUC-004", "Statement QA Checker.py", "Python Script", "Client statements", "J. Okafor", "", "Medium", "Y", "2026-02-10", "2025-06-30", "Y", "N", "N", "Y", 2, 2],
    ["EUC-005", "Mutual Fund NAV Variance.xlsx", "Excel Workbook", "Fund pricing", "S. Martin", "D. Lee", "High", "N", "2026-10-30", "2026-11-15", "N", "Y", "Y", "Y", 4, 5],
    ["EUC-006", "Onboarding KYC Checklist.xlsx", "Excel Workbook", "Account onboarding", "", "", "Medium", "Y", "", "2025-03-12", "N", "N", "N", "N", 7, 12],
    ["EUC-007", "Fee Accrual Calculator.xlsm", "VBA Macro", "Fee billing", "P. Garcia", "A. Singh", "High", "Y", "2025-07-01", "2026-01-20", "N", "Y", "N", "N", 3, 2],
    ["EUC-008", "Corporate Actions Log.xlsx", "Excel Workbook", "Corporate actions", "R. Patel", "M. Chen", "Low", "N", "2026-06-01", "2026-06-01", "Y", "Y", "Y", "Y", 1, 6],
    ["EUC-009", "Ops Volume Dashboard.pbix", "Power BI Report", "Management reporting", "K. Wong", "", "Medium", "N", "2026-11-01", "2026-11-01", "Y", "Y", "Y", "N", 0, 25],
    ["EUC-010", "Transfer Rejects Tracker.accdb", "Access Database", "Account transfers", "D. Lee", "", "High", "Y", "2024-12-15", "2025-01-10", "N", "N", "N", "N", 8, 6],
    ["EUC-011", "Trade Break Aging.py", "Python Script", "Trade processing", "A. Singh", "J. Okafor", "Medium", "N", "2026-10-12", "2026-10-12", "Y", "Y", "Y", "Y", 1, 3],
    ["EUC-012", "Client Letter Mail Merge.docm", "Word Macro", "Client communications", "S. Martin", "", "Low", "Y", "2026-04-04", "2026-04-04", "N", "Y", "N", "N", 2, 10],
]

TRADE_FIELDS = ["trade_id", "account", "trade_date", "settle_date", "amount", "counterparty"]
APPROVED = ["CDS", "DTC", "FUNDSERV", "EUROCLEAR"]


def make_trades(seed=1515):
    rnd = random.Random(seed)
    trades = []
    for i in range(1, 61):
        trade_date = "2026-12-01"
        settle = "2026-12-02" if rnd.random() < 0.7 else "2026-12-03"
        amount = round(rnd.uniform(500, 250000), 2)
        cp = rnd.choice(APPROVED)
        trades.append([f"T{i:04d}", f"4{rnd.randint(10000000, 99999999)}", trade_date, settle, f"{amount:.2f}", cp])
    # Planted exceptions (each rule at least twice, plus one trade breaking two rules)
    trades[4][3] = ""                       # missing settlement date
    trades[17][3] = ""
    trades[9][3] = "2026-11-28"             # settles before trade date
    trades[22][3] = "2026-11-30"
    trades[12][4] = "1250000.00"            # over limit
    trades[33][4] = "4800000.00"
    trades[27][5] = "NEWBROKERX"            # unknown counterparty
    trades[41][5] = "ACME SECURITIES"
    trades[30][4] = "0.00"                  # non-positive amount
    trades[50][4] = "-1500.00"
    trades[55][3] = ""                      # two rules on one trade
    trades[55][5] = "UNLISTED"
    return trades


def write_csv(path, header, rows):
    # CRLF line endings so VBA "Line Input" reads each row separately
    with open(path, "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh, lineterminator="\r\n")
        w.writerow(header)
        w.writerows(rows)


def main():
    os.makedirs(DATA, exist_ok=True)
    write_csv(os.path.join(DATA, "euc_inventory.csv"), INVENTORY_FIELDS, INVENTORY)
    write_csv(os.path.join(DATA, "trades.csv"), TRADE_FIELDS, make_trades())
    print(f"data written: {len(INVENTORY)} EUC records, 60 trades")
    return 0


if __name__ == "__main__":
    sys.exit(main())
