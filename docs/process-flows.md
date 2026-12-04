# Process Flows

## 1. Daily trade exceptions

### Current state (manual, VBA macro)
```mermaid
flowchart TD
    A[Analyst downloads trades CSV] --> B[Opens Exceptions .xlsm on shared drive]
    B --> C{Macros enabled?}
    C -- No --> B
    C -- Yes --> D[Runs macro]
    D --> E[Copies exceptions into email]
    E --> F[Investigates breaks]
    B -. no owner backup, no tests, open access .-> R((Control risk))
```

### Future state (automated, governed)
```mermaid
flowchart TD
    A[Trades file lands in team folder] --> B[trade_exceptions.py runs on schedule]
    B --> C[Unit-tested rules, masked accounts]
    C --> D[Exceptions CSV + Power BI page]
    D --> E[Analyst investigates breaks]
    B --> G[(Git: version control + change log)]
    D --> H{Volume grows?}
    H -- Yes --> I[Same logic in Databricks PySpark job]
```

## 2. EUC registration and review

### Current state
```mermaid
flowchart TD
    A[Team builds a spreadsheet or macro] --> B[Emails a form to EUC Governance, sometimes]
    B --> C[Manual entry into inventory]
    C --> D[Annual review by email]
    D --> E[Gaps tracked in separate files]
```

### Future state
```mermaid
flowchart TD
    A[Owner registers tool in Power Apps form] --> B[(EUC Register)]
    B --> C[euc_review.py checks rules G01-G08]
    C --> D[Gap report + risk score]
    D --> E{Client data / no owner / overdue test?}
    E -- Yes --> F[Escalate to Compliance / Governance & Control]
    E -- No --> G[Owner fixes; remediation plan]
    F --> G
    G --> H[Power BI dashboard tracks closure]
    H --> C
```
