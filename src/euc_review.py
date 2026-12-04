"""EUC governance review: checks every tool in the EUC inventory against the governance rules,
scores risk, lists escalations and automation opportunities, and prepares Power BI tables.

Usage: python euc_review.py [--as-of YYYY-MM-DD]
"""
import csv
import json
import os
import sys
from datetime import date

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")
REPORTS = os.path.join(ROOT, "reports")
POWERBI_DATA = os.path.join(ROOT, "powerbi", "data")
RULES_FILE = os.path.join(ROOT, "config", "governance_rules.json")

SEVERITY_WEIGHT = {"High": 3, "Medium": 2, "Low": 1}
CRITICALITY_WEIGHT = {"High": 3, "Medium": 2, "Low": 1}

TARGET_TOOL = {
    "VBA Macro": "Python script in Git with unit tests (or Databricks job for large data)",
    "Excel Workbook": "Power Apps form + SharePoint/Dataverse list, Power BI for reporting",
    "Access Database": "Power Apps + Dataverse (or SQL table) with role-based access",
    "Python Script": "Move into governed repo with CI tests and access control",
    "Word Macro": "Power Automate document generation from approved template",
    "Power BI Report": "Certified Power BI dataset with documented owner",
}


def load_rules(path=RULES_FILE):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)["rules"]


def load_inventory(path=None):
    path = path or os.path.join(DATA, "euc_inventory.csv")
    with open(path, newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def _days_since(value, as_of):
    if not value:
        return None
    y, m, d = (int(x) for x in value.split("-"))
    return (as_of - date(y, m, d)).days


def rule_passes(rule_id, euc, as_of):
    crit = euc["criticality"]
    if rule_id == "G01":
        return bool(euc["owner"].strip())
    if rule_id == "G02":
        return crit != "High" or bool(euc["backup_owner"].strip())
    if rule_id == "G03":
        limit = 180 if crit == "High" else 365
        days = _days_since(euc["last_tested"], as_of)
        return days is not None and days <= limit
    if rule_id == "G04":
        days = _days_since(euc["last_reviewed"], as_of)
        return days is not None and days <= 365
    if rule_id == "G05":
        return crit == "Low" or euc["version_control"] == "Y"
    if rule_id == "G06":
        return euc["client_data"] != "Y" or euc["access_restricted"] == "Y"
    if rule_id == "G07":
        return euc["documented"] == "Y"
    if rule_id == "G08":
        return crit != "High" or euc["change_log"] == "Y"
    raise ValueError(f"unknown rule {rule_id}")


def rating(score):
    if score == 0:
        return "Compliant"
    if score <= 6:
        return "Low"
    if score <= 18:
        return "Medium"
    return "High"


def review(inventory, rules, as_of):
    gaps, scored = [], []
    for euc in inventory:
        euc_gaps = [r for r in rules if not rule_passes(r["id"], euc, as_of)]
        for r in euc_gaps:
            gaps.append({"euc_id": euc["euc_id"], "rule_id": r["id"], "rule": r["name"],
                         "severity": r["severity"], "remediation": r["remediation"]})
        score = CRITICALITY_WEIGHT[euc["criticality"]] * sum(SEVERITY_WEIGHT[r["severity"]] for r in euc_gaps)
        row = dict(euc)
        row.update({"gap_count": len(euc_gaps), "risk_score": score, "risk_rating": rating(score),
                    "annual_manual_hours": int(euc["manual_hours_per_week"]) * 52})
        scored.append(row)
    return scored, gaps


def escalations(scored, gaps):
    """Gaps that must go to EUC Governance / Compliance rather than be fixed quietly by the owner."""
    by_euc = {}
    for g in gaps:
        by_euc.setdefault(g["euc_id"], set()).add(g["rule_id"])
    out = []
    for e in scored:
        ids = by_euc.get(e["euc_id"], set())
        reasons = []
        if "G06" in ids:
            reasons.append(("Client data in a tool without restricted access", "Compliance + EUC Governance", "Restrict access within 5 business days"))
        if "G01" in ids:
            reasons.append(("No accountable owner", "Business manager + EUC Governance", "Assign owner before next use"))
        if e["criticality"] == "High" and "G03" in ids:
            reasons.append(("High-criticality tool not tested in last 180 days", "Governance & Control", "Re-test and attach evidence"))
        for reason, to, action in reasons:
            out.append({"euc_id": e["euc_id"], "name": e["name"], "issue": reason, "escalate_to": to, "action": action})
    return out


def opportunities(scored):
    ranked = sorted(scored, key=lambda e: (e["annual_manual_hours"], e["risk_score"]), reverse=True)
    return [{"euc_id": e["euc_id"], "name": e["name"], "type": e["type"], "annual_manual_hours": e["annual_manual_hours"],
             "risk_rating": e["risk_rating"], "recommended_solution": TARGET_TOOL.get(e["type"], "Review with EUC Governance")}
            for e in ranked if e["annual_manual_hours"] >= 100]


def _write_csv(path, rows, fields):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=fields, extrasaction="ignore")
        w.writeheader()
        w.writerows(rows)


def _md_table(rows, fields):
    lines = ["| " + " | ".join(fields) + " |", "|" + "---|" * len(fields)]
    for r in rows:
        lines.append("| " + " | ".join(str(r[f]) for f in fields) + " |")
    return "\n".join(lines)


def write_outputs(scored, gaps, rules, esc, opps, as_of):
    os.makedirs(REPORTS, exist_ok=True)
    _write_csv(os.path.join(REPORTS, "euc_gap_report.csv"), gaps, ["euc_id", "rule_id", "rule", "severity", "remediation"])
    _write_csv(os.path.join(REPORTS, "euc_risk_register.csv"), scored,
               ["euc_id", "name", "type", "business_process", "owner", "criticality", "client_data",
                "gap_count", "risk_score", "risk_rating", "annual_manual_hours"])
    _write_csv(os.path.join(REPORTS, "escalations.csv"), esc, ["euc_id", "name", "issue", "escalate_to", "action"])

    # Power BI star schema
    _write_csv(os.path.join(POWERBI_DATA, "dim_euc.csv"), scored,
               ["euc_id", "name", "type", "business_process", "owner", "criticality", "client_data", "users",
                "gap_count", "risk_score", "risk_rating", "annual_manual_hours"])
    _write_csv(os.path.join(POWERBI_DATA, "fact_gaps.csv"), gaps, ["euc_id", "rule_id", "severity"])
    _write_csv(os.path.join(POWERBI_DATA, "dim_rules.csv"), rules, ["id", "name", "severity", "remediation"])

    ratings = {}
    for e in scored:
        ratings[e["risk_rating"]] = ratings.get(e["risk_rating"], 0) + 1
    by_rule = {}
    for g in gaps:
        by_rule[g["rule"]] = by_rule.get(g["rule"], 0) + 1
    summary = {"as_of": as_of.isoformat(), "euc_count": len(scored), "gap_count": len(gaps),
               "compliant": ratings.get("Compliant", 0), "ratings": ratings, "gaps_by_rule": by_rule,
               "escalations": len(esc), "opportunity_hours": sum(o["annual_manual_hours"] for o in opps)}
    with open(os.path.join(REPORTS, "review_summary.json"), "w", encoding="utf-8") as fh:
        json.dump(summary, fh, indent=2)

    plan = [f"# EUC Remediation Plan (as of {as_of.isoformat()})", "",
            f"{len(scored)} EUC tools reviewed against {len(rules)} governance rules: "
            f"{len(gaps)} gaps found, {summary['compliant']} tools fully compliant, {len(esc)} items escalated.", "",
            "## Highest-risk tools first", ""]
    top = sorted(scored, key=lambda e: e["risk_score"], reverse=True)
    plan.append(_md_table([e for e in top if e["risk_score"] > 0],
                          ["euc_id", "name", "criticality", "gap_count", "risk_score", "risk_rating"]))
    plan += ["", "## Gaps and agreed fixes", ""]
    plan.append(_md_table(sorted(gaps, key=lambda g: (g["euc_id"], g["rule_id"])),
                          ["euc_id", "rule_id", "rule", "severity", "remediation"]))
    with open(os.path.join(REPORTS, "remediation_plan.md"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(plan) + "\n")

    esc_md = ["# Escalation Log", "",
              "Issues that need approval or action outside the tool owner's control.", ""]
    esc_md.append(_md_table(esc, ["euc_id", "name", "issue", "escalate_to", "action"]) if esc else "No escalations.")
    with open(os.path.join(REPORTS, "escalations.md"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(esc_md) + "\n")

    opp_md = ["# Automation Opportunities", "",
              f"Tools with 100+ manual hours a year, ranked by hours then risk. "
              f"Total: {summary['opportunity_hours']:,} hours a year.", ""]
    opp_md.append(_md_table(opps, ["euc_id", "name", "type", "annual_manual_hours", "risk_rating", "recommended_solution"]))
    with open(os.path.join(REPORTS, "automation_opportunities.md"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(opp_md) + "\n")
    return summary


def main(argv):
    as_of = date.today()
    if len(argv) == 3 and argv[1] == "--as-of":
        y, m, d = (int(x) for x in argv[2].split("-"))
        as_of = date(y, m, d)
    rules = load_rules()
    scored, gaps = review(load_inventory(), rules, as_of)
    esc = escalations(scored, gaps)
    opps = opportunities(scored)
    s = write_outputs(scored, gaps, rules, esc, opps, as_of)
    print(f"{s['euc_count']} EUCs reviewed, {s['gap_count']} gaps, {s['escalations']} escalations, "
          f"{s['opportunity_hours']:,} automatable hours/year")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
