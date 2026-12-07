import os
import sys
from pathlib import Path

# If launched with a Python that lacks the dependencies, re-run with dbt-env.
DBT_ENV_PYTHON = Path.home() / "dbt-env" / "bin" / "python"
try:
    import duckdb
    import pandas as pd
except ModuleNotFoundError:
    if DBT_ENV_PYTHON.exists() and Path(sys.executable) != DBT_ENV_PYTHON:
        os.execv(str(DBT_ENV_PYTHON), [str(DBT_ENV_PYTHON), *sys.argv])
    raise

# Usage: python scripts/load_retail.py [path/to/online_retail_II.xlsx]
# Default: the .xlsx sits in the folder that contains this dbt project.
project_dir = Path(__file__).resolve().parent.parent
excel_file = Path(sys.argv[1]) if len(sys.argv) > 1 else project_dir.parent / "online_retail_II.xlsx"
db_file = project_dir / "dev.duckdb"

print(f"Reading {excel_file.name} (this takes a few minutes)...")
df = pd.concat(pd.read_excel(excel_file, sheet_name=None).values(), ignore_index=True)

# Invoice (e.g. 'C489449') and StockCode (e.g. 'POST') mix numbers and text.
for col in ("Invoice", "StockCode"):
    if col in df.columns:
        df[col] = df[col].astype(str)

con = duckdb.connect(str(db_file))
con.sql("create schema if not exists raw")
con.sql("create or replace table raw.online_retail as select * from df")
print(con.sql("select count(*) from raw.online_retail").fetchall())
con.close()
