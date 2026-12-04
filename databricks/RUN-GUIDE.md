# Run the PySpark Notebook in Databricks Free Edition (about 30 minutes)

1. Sign up for **Databricks Free Edition** at databricks.com (free, no credit card).
2. Upload the data: **New > Add or upload data > Upload files to a volume** > catalog `workspace`, schema `default`,
   create volume `rosehall` > upload `data\trades.csv`.
3. Import the notebook: **Workspace > (your folder) > Import > File** > `databricks\trade_exceptions_databricks.py`.
4. Attach **Serverless** compute and click **Run all**.
5. The last cell should print: `PySpark result matches the parallel run: 12 exceptions`.
6. Screenshot the results and save it as `databricks\run.png`. Rerun the lab: R09 turns to PASS.

If your path differs, change the `trades_path` widget at the top of the notebook.
