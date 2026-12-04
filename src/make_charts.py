"""Draws the README graphics as SVG (no extra libraries): banner, gaps by rule, risk by tool.
Each SVG has its own light background so it reads well in GitHub light and dark mode."""
import csv
import json
import os
import sys
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "docs", "assets")
NAVY, TEAL, CORAL, AMBER, GREEN, INK, MUTED = "#1F3864", "#2A9D8F", "#E76F51", "#F4A261", "#57A773", "#1B1B1B", "#5F6B7A"
FONT = "Segoe UI, Helvetica, Arial, sans-serif"
RATING_COLOR = {"High": CORAL, "Medium": AMBER, "Low": TEAL, "Compliant": GREEN}


def save(name, svg):
    os.makedirs(ASSETS, exist_ok=True)
    with open(os.path.join(ASSETS, name), "w", encoding="utf-8") as fh:
        fh.write(svg)


def banner(summary):
    stats = [(str(summary["euc_count"]), "EUC tools reviewed"), (str(summary["gap_count"]), "control gaps found"),
             (str(summary["escalations"]), "risks escalated"), (f"{summary['opportunity_hours']:,}", "hours/yr to automate")]
    pills = []
    for i, (num, label) in enumerate(stats):
        x = 60 + i * 270
        pills.append(f'<g class="pill" style="animation-delay:{0.25 + i * 0.15:.2f}s">'
                     f'<rect x="{x}" y="166" width="250" height="84" rx="14" fill="#FFFFFF" fill-opacity="0.10" stroke="#FFFFFF" stroke-opacity="0.18"/>'
                     f'<text x="{x + 22}" y="206" font-size="32" font-weight="700" fill="#FFFFFF">{escape(num)}</text>'
                     f'<text x="{x + 22}" y="234" font-size="15" fill="#C9D7EE">{escape(label)}</text></g>')
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="290" viewBox="0 0 1200 290" font-family="{FONT}">
  <style>
    .pill {{ animation: rise .7s cubic-bezier(.2,.8,.2,1) both; }}
    .title {{ animation: fade .8s ease-out both; }}
    @keyframes rise {{ from {{ opacity: 0; transform: translateY(14px); }} to {{ opacity: 1; transform: none; }} }}
    @keyframes fade {{ from {{ opacity: 0; }} to {{ opacity: 1; }} }}
    @keyframes drift {{ 0%,100% {{ transform: translate(0,0); }} 50% {{ transform: translate(-18px,10px); }} }}
    .orb {{ animation: drift 9s ease-in-out infinite; }}
    @media (prefers-reduced-motion: reduce) {{ .pill,.title,.orb {{ animation: none; }} }}
  </style>
  <defs>
    <linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#101F3A"/><stop offset="1" stop-color="{NAVY}"/></linearGradient>
    <radialGradient id="o1"><stop offset="0" stop-color="{TEAL}" stop-opacity=".55"/><stop offset="1" stop-color="{TEAL}" stop-opacity="0"/></radialGradient>
    <radialGradient id="o2"><stop offset="0" stop-color="{AMBER}" stop-opacity=".45"/><stop offset="1" stop-color="{AMBER}" stop-opacity="0"/></radialGradient>
    <pattern id="grid" width="28" height="28" patternUnits="userSpaceOnUse"><path d="M28 0H0V28" fill="none" stroke="#FFFFFF" stroke-opacity=".05"/></pattern>
  </defs>
  <rect width="1200" height="290" rx="20" fill="url(#g)"/>
  <rect width="1200" height="290" rx="20" fill="url(#grid)"/>
  <circle class="orb" cx="1080" cy="40" r="190" fill="url(#o1)"/>
  <circle class="orb" cx="840" cy="300" r="150" fill="url(#o2)" style="animation-delay:-4s"/>
  <g class="title">
    <text x="60" y="66" font-size="14" font-weight="700" letter-spacing="3" fill="{TEAL}">BUSINESS ANALYSIS  &#183;  AUTOMATION  &#183;  EUC GOVERNANCE</text>
    <text x="60" y="114" font-size="46" font-weight="800" fill="#FFFFFF">Rose Hall EUC Governance Lab</text>
    <text x="60" y="146" font-size="19" fill="#C9D7EE">Find every risky spreadsheet, macro and script. Prove what's wrong. Fix it with tested automation.</text>
  </g>
  {"".join(pills)}
</svg>'''


def hbar(title, subtitle, rows, color_of, width=900, suffix=""):
    """rows: list of (label, value, color_key)"""
    bar_h, gap, left, top = 26, 12, 330, 86
    height = top + len(rows) * (bar_h + gap) + 30
    vmax = max([v for _, v, _ in rows] + [1])
    span = width - left - 90
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}" font-family="{FONT}">',
             f'<rect width="{width}" height="{height}" rx="14" fill="#FFFFFF" stroke="#E3E8EF"/>',
             f'<text x="28" y="42" font-size="22" font-weight="700" fill="{INK}">{escape(title)}</text>',
             f'<text x="28" y="66" font-size="14" fill="{MUTED}">{escape(subtitle)}</text>',
             '<style>.bar{transform-box:fill-box;transform-origin:left center;animation:grow 1s cubic-bezier(.2,.8,.2,1) both}'
             '.val{animation:fade .5s ease-out both}'
             '@keyframes grow{from{transform:scaleX(0)}to{transform:scaleX(1)}}'
             '@keyframes fade{from{opacity:0}to{opacity:1}}'
             '@media (prefers-reduced-motion: reduce){.bar,.val{animation:none}}</style>']
    for i, (label, value, key) in enumerate(rows):
        y = top + i * (bar_h + gap)
        w = max(4, int(span * value / vmax))
        parts.append(f'<text x="{left - 12}" y="{y + 18}" font-size="14" fill="{INK}" text-anchor="end">{escape(label)}</text>')
        parts.append(f'<rect x="{left}" y="{y}" width="{span}" height="{bar_h}" rx="6" fill="#F1F4F8"/>')
        d = 0.15 + i * 0.07
        parts.append(f'<rect class="bar" style="animation-delay:{d:.2f}s" x="{left}" y="{y}" width="{w}" height="{bar_h}" rx="6" fill="{color_of(key)}"/>')
        parts.append(f'<text class="val" style="animation-delay:{d + 0.6:.2f}s" x="{left + w + 10}" y="{y + 18}" font-size="14" font-weight="700" fill="{INK}">{value}{suffix}</text>')
    parts.append("</svg>")
    return "\n".join(parts)


def main():
    with open(os.path.join(ROOT, "reports", "review_summary.json"), encoding="utf-8") as fh:
        summary = json.load(fh)
    with open(os.path.join(ROOT, "reports", "euc_risk_register.csv"), newline="", encoding="utf-8") as fh:
        risk = list(csv.DictReader(fh))

    save("banner.svg", banner(summary))

    by_rule = sorted(summary["gaps_by_rule"].items(), key=lambda kv: kv[1], reverse=True)
    save("gaps_by_rule.svg", hbar("Where the control gaps are", "Number of tools failing each governance rule",
                                  [(k if len(k) <= 40 else k[:38] + "...", v, None) for k, v in by_rule], lambda _: NAVY))

    top = sorted(risk, key=lambda r: int(r["risk_score"]), reverse=True)
    save("risk_by_tool.svg", hbar("Risk score by tool", "Criticality weight x severity of open gaps (colour = rating)",
                                  [(f'{r["euc_id"]}  {r["name"][:30]}', int(r["risk_score"]), r["risk_rating"]) for r in top],
                                  lambda k: RATING_COLOR.get(k, NAVY)))
    opp = sorted(risk, key=lambda r: int(r["annual_manual_hours"]), reverse=True)
    opp = [r for r in opp if int(r["annual_manual_hours"]) >= 100]
    save("hours_by_tool.svg", hbar("Where automation pays off", "Manual hours a year per tool (colour = risk rating)",
                                   [(f'{r["euc_id"]}  {r["name"][:30]}', int(r["annual_manual_hours"]), r["risk_rating"]) for r in opp],
                                   lambda k: RATING_COLOR.get(k, NAVY), suffix=" h"))
    print("charts written to docs/assets")
    return 0


if __name__ == "__main__":
    sys.exit(main())
