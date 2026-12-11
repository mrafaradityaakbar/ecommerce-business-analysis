"""DuckDB helpers: register the Olist CSVs as views and run numbered .sql files."""
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "data" / "raw"
SQL = ROOT / "sql"


def connect(raw_dir=RAW):
    """In-memory DuckDB connection with one view per CSV (olist_orders_dataset.csv -> orders),
    plus the shared functions and views in sql/functions.sql and sql/base_views.sql."""
    con = duckdb.connect()
    con.execute((SQL / "functions.sql").read_text(encoding="utf-8"))
    for csv in sorted(Path(raw_dir).glob("*.csv")):
        name = csv.stem.removeprefix("olist_").removesuffix("_dataset")
        con.execute(f"CREATE VIEW {name} AS SELECT * FROM read_csv_auto('{csv.as_posix()}')")
    con.execute((SQL / "base_views.sql").read_text(encoding="utf-8"))
    return con


def run_sql(con, filename):
    """Run sql/<filename> and return the result as a DataFrame."""
    return con.execute((SQL / filename).read_text(encoding="utf-8")).df()
