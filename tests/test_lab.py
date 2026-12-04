import os
import sys
import unittest
from datetime import date

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "src"))

import euc_review  # noqa: E402
import trade_exceptions as te  # noqa: E402


def trade(**kw):
    base = {"trade_id": "T1", "account": "412345678", "trade_date": "2026-12-01",
            "settle_date": "2026-12-02", "amount": "100.00", "counterparty": "CDS"}
    base.update(kw)
    return base


class TradeExceptionRules(unittest.TestCase):
    def test_clean_trade_has_no_exceptions(self):
        self.assertEqual(te.check_trade(trade()), [])

    def test_missing_settlement_date(self):
        self.assertEqual(te.check_trade(trade(settle_date="")), ["MISSING_SETTLEMENT_DATE"])

    def test_settles_before_trade_date(self):
        self.assertEqual(te.check_trade(trade(settle_date="2026-11-28")), ["SETTLES_BEFORE_TRADE"])

    def test_limit_is_exclusive(self):
        self.assertEqual(te.check_trade(trade(amount="1000000.00")), [])
        self.assertEqual(te.check_trade(trade(amount="1000000.01")), ["OVER_LIMIT"])

    def test_zero_and_negative_amounts(self):
        self.assertIn("NON_POSITIVE_AMOUNT", te.check_trade(trade(amount="0")))
        self.assertIn("NON_POSITIVE_AMOUNT", te.check_trade(trade(amount="-5")))

    def test_unknown_counterparty_case_insensitive(self):
        self.assertEqual(te.check_trade(trade(counterparty="dtc")), [])
        self.assertEqual(te.check_trade(trade(counterparty="ACME")), ["UNKNOWN_COUNTERPARTY"])

    def test_one_trade_can_break_two_rules(self):
        self.assertEqual(te.check_trade(trade(settle_date="", counterparty="X")),
                         ["MISSING_SETTLEMENT_DATE", "UNKNOWN_COUNTERPARTY"])

    def test_account_numbers_are_masked(self):
        rows = te.find_exceptions([trade(settle_date="")])
        self.assertEqual(rows[0]["account"], "*****5678")
        self.assertEqual(te.mask_account("12"), "****")


class EucGovernanceRules(unittest.TestCase):
    AS_OF = date(2026, 12, 5)

    def euc(self, **kw):
        base = {"euc_id": "E1", "name": "x", "type": "Excel Workbook", "owner": "A", "backup_owner": "B",
                "criticality": "High", "client_data": "Y", "last_tested": "2026-11-01", "last_reviewed": "2026-11-01",
                "version_control": "Y", "access_restricted": "Y", "documented": "Y", "change_log": "Y",
                "manual_hours_per_week": "2", "users": "3"}
        base.update(kw)
        return base

    def gaps(self, **kw):
        rules = euc_review.load_rules()
        _, gaps = euc_review.review([self.euc(**kw)], rules, self.AS_OF)
        return sorted(g["rule_id"] for g in gaps)

    def test_fully_compliant_tool(self):
        self.assertEqual(self.gaps(), [])

    def test_missing_owner_and_backup(self):
        self.assertEqual(self.gaps(owner="", backup_owner=""), ["G01", "G02"])

    def test_backup_owner_only_required_for_high(self):
        self.assertEqual(self.gaps(criticality="Medium", backup_owner=""), [])

    def test_testing_window_depends_on_criticality(self):
        self.assertEqual(self.gaps(last_tested="2026-03-01"), ["G03"])            # >180 days, High
        self.assertEqual(self.gaps(criticality="Medium", last_tested="2026-03-01"), [])
        self.assertEqual(self.gaps(last_tested=""), ["G03"])

    def test_client_data_needs_restricted_access(self):
        self.assertEqual(self.gaps(access_restricted="N"), ["G06"])
        self.assertEqual(self.gaps(client_data="N", access_restricted="N"), [])

    def test_risk_rating_and_escalation(self):
        rules = euc_review.load_rules()
        scored, gaps = euc_review.review([self.euc(owner="", access_restricted="N")], rules, self.AS_OF)
        self.assertEqual(scored[0]["risk_score"], 3 * (3 + 3))
        self.assertEqual(scored[0]["risk_rating"], "Medium")
        issues = {e["issue"] for e in euc_review.escalations(scored, gaps)}
        self.assertIn("No accountable owner", issues)
        self.assertIn("Client data in a tool without restricted access", issues)


if __name__ == "__main__":
    unittest.main()
