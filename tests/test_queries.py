"""Tests for the SQL layer. Data tests skip when data/raw has no CSVs (for example in CI)."""
import duckdb
import pytest

from src.db import RAW, SQL, connect, run_sql

needs_data = pytest.mark.skipif(not any(RAW.glob("*.csv")), reason="Olist CSVs not in data/raw")


def test_haversine_sao_paulo_to_rio():
    con = duckdb.connect()
    con.execute((SQL / "functions.sql").read_text(encoding="utf-8"))
    km = con.execute("SELECT haversine_km(-23.5505, -46.6333, -22.9068, -43.1729)").fetchone()[0]
    assert 350 < km < 370  # known straight-line distance is about 360 km


@pytest.fixture(scope="module")
def con():
    return connect()


@needs_data
@pytest.mark.parametrize("sql_file", sorted(p.name for p in SQL.glob("[0-9][0-9]_*.sql")))
def test_query_runs(con, sql_file):
    assert len(run_sql(con, sql_file)) > 0


@needs_data
def test_repeat_rate_is_a_share(con):
    row = run_sql(con, "05_repeat_purchase_rate.sql").iloc[0]
    assert 0 < row["repeat_rate"] < 1
    assert row["repeat_rate"] <= row["multi_order_rate_incl_same_day"]


@needs_data
def test_customers_counted_by_unique_id(con):
    row = run_sql(con, "05_repeat_purchase_rate.sql").iloc[0]
    unique_ids = con.execute("SELECT COUNT(DISTINCT customer_unique_id) FROM valid_orders").fetchone()[0]
    assert row["customers"] == unique_ids
    assert row["customers"] < row["customer_id_count"]  # customer_id is one per order


@needs_data
def test_geo_prefix_has_one_row_per_prefix(con):
    rows, prefixes = con.execute("SELECT COUNT(*), COUNT(DISTINCT zip_prefix) FROM geo_prefix").fetchone()
    assert rows == prefixes


@needs_data
def test_rfm_summary_matches_scores(con):
    scores = run_sql(con, "07_rfm_scores.sql")
    summary = run_sql(con, "08_rfm_segment_summary.sql")
    counts = scores["segment"].value_counts()
    assert summary.set_index("segment")["customers"].to_dict() == counts.to_dict()
