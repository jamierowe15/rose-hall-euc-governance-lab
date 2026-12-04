"""Python replacement for the legacy 'Daily Trade Exceptions Report' VBA macro (EUC-001).

Same five rules as the macro, but version-controlled, unit-tested and with account numbers masked.
Usage: python trade_exceptions.py <trades.csv> <output.csv>
"""
import csv
import sys

APPROVED_COUNTERPARTIES = {"CDS", "DTC", "FUNDSERV", "EUROCLEAR"}
AMOUNT_LIMIT = 1_000_000.00

RULES = [
    "MISSING_SETTLEMENT_DATE",
    "SETTLES_BEFORE_TRADE",
    "OVER_LIMIT",
    "NON_POSITIVE_AMOUNT",
    "UNKNOWN_COUNTERPARTY",
]


def mask_account(account):
    account = (account or "").strip()
    if len(account) <= 4:
        return "****"
    return "*" * (len(account) - 4) + account[-4:]


def check_trade(trade):
    """Return the list of rule names this trade breaks (empty list = clean)."""
    hits = []
    settle = (trade.get("settle_date") or "").strip()
    trade_date = (trade.get("trade_date") or "").strip()
    try:
        amount = float(trade.get("amount") or 0)
    except ValueError:
        amount = 0.0
    if settle == "":
        hits.append("MISSING_SETTLEMENT_DATE")
    elif settle < trade_date:  # ISO dates compare correctly as text
        hits.append("SETTLES_BEFORE_TRADE")
    if amount > AMOUNT_LIMIT:
        hits.append("OVER_LIMIT")
    if amount <= 0:
        hits.append("NON_POSITIVE_AMOUNT")
    if (trade.get("counterparty") or "").strip().upper() not in APPROVED_COUNTERPARTIES:
        hits.append("UNKNOWN_COUNTERPARTY")
    return hits


def find_exceptions(trades):
    rows = []
    for t in trades:
        for rule in check_trade(t):
            rows.append({"trade_id": t["trade_id"], "account": mask_account(t.get("account")), "exception": rule})
    return rows


def run(input_csv, output_csv):
    with open(input_csv, newline="", encoding="utf-8") as fh:
        trades = list(csv.DictReader(fh))
    rows = find_exceptions(trades)
    with open(output_csv, "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=["trade_id", "account", "exception"])
        w.writeheader()
        w.writerows(rows)
    return len(trades), rows


def main(argv):
    if len(argv) != 3:
        print(__doc__)
        return 2
    total, rows = run(argv[1], argv[2])
    print(f"{total} trades checked, {len(rows)} exceptions written to {argv[2]}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
