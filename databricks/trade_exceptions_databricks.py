# Databricks notebook source
# MAGIC %md
# MAGIC # Trade Exceptions (PySpark)
# MAGIC Same five rules as the retired VBA macro and `src/trade_exceptions.py`, written in PySpark so it scales
# MAGIC to a full day of trades. Upload `data/trades.csv` to a volume first (see `databricks/RUN-GUIDE.md`).

# COMMAND ----------

dbutils.widgets.text("trades_path", "/Volumes/workspace/default/rosehall/trades.csv")
trades_path = dbutils.widgets.get("trades_path")

# COMMAND ----------

from pyspark.sql import functions as F

APPROVED = ["CDS", "DTC", "FUNDSERV", "EUROCLEAR"]
LIMIT = 1000000.00

trades = (spark.read.option("header", True).csv(trades_path)
          .withColumn("amount", F.col("amount").cast("double"))
          .withColumn("settle_date", F.when(F.trim("settle_date") == "", None).otherwise(F.col("settle_date"))))

rules = F.array(
    F.when(F.col("settle_date").isNull(), F.lit("MISSING_SETTLEMENT_DATE")),
    F.when(F.col("settle_date") < F.col("trade_date"), F.lit("SETTLES_BEFORE_TRADE")),
    F.when(F.col("amount") > LIMIT, F.lit("OVER_LIMIT")),
    F.when(F.col("amount") <= 0, F.lit("NON_POSITIVE_AMOUNT")),
    F.when(~F.upper(F.trim("counterparty")).isin(APPROVED), F.lit("UNKNOWN_COUNTERPARTY")),
)

exceptions = (trades
              .withColumn("exception", F.explode(F.filter(rules, lambda r: r.isNotNull())))
              .withColumn("account", F.concat(F.lit("*****"), F.substring("account", -4, 4)))   # mask account numbers
              .select("trade_id", "account", "exception")
              .orderBy("trade_id", "exception"))

display(exceptions)

# COMMAND ----------

display(exceptions.groupBy("exception").count().orderBy(F.desc("count")))

# COMMAND ----------

# Expected result with the lab data: 12 exceptions, identical to the Python and VBA versions.
assert exceptions.count() == 12, "Exception count differs from the Python/VBA parallel run"
print("PySpark result matches the parallel run: 12 exceptions")
