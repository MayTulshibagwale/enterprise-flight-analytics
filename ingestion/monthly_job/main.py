"""
EFAP monthly ingestion job.
 
Downloads one month of BTS On-Time Performance data, stages it in GCS,
and loads it into the Bronze/raw BigQuery table.
 
Behaviour:
  - If TARGET_YEAR / TARGET_MONTH are set, loads that month.
  - Otherwise loads the month after the latest one already in flights_raw.
  - Exits 0 (success, nothing to do) if BTS has not published the month yet.
  - Deletes any existing rows for the month before loading, so re-runs are safe.
  - Fails loudly if the loaded row count is wildly different from the same
    month a year earlier.
"""
 
import io
import os
import sys
import zipfile
import logging
from datetime import date
 
import requests
from google.cloud import bigquery, storage
 
logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
log = logging.getLogger("efap-ingest")
 
PROJECT = os.environ.get("GCP_PROJECT", "efap-platform-501017")
BUCKET = os.environ.get("BRONZE_BUCKET", "efap-bronze-data")
RAW_TABLE = os.environ.get("RAW_TABLE", "silver_aviation.flights_raw")
DATE_COLUMN = "FlightDate"
 
URL_TEMPLATE = (
    "https://transtats.bts.gov/PREZIP/"
    "On_Time_Reporting_Carrier_On_Time_Performance_1987_present_{year}_{month}.zip"
)
 
# A month whose row count falls outside this fraction of the same month last
# year is treated as suspicious rather than silently accepted.
COUNT_TOLERANCE = 0.15
 
bq = bigquery.Client(project=PROJECT)
gcs = storage.Client(project=PROJECT)
 
 
def next_month_to_load():
    """Return (year, month) for the month after the latest already loaded."""
    query = f"SELECT MAX({DATE_COLUMN}) AS latest FROM `{PROJECT}.{RAW_TABLE}`"
    latest = list(bq.query(query).result())[0].latest
    if latest is None:
        raise RuntimeError("flights_raw is empty; set TARGET_YEAR/TARGET_MONTH explicitly")
    year, month = latest.year, latest.month
    return (year + 1, 1) if month == 12 else (year, month + 1)
 
 
def resolve_target():
    y = os.environ.get("TARGET_YEAR")
    m = os.environ.get("TARGET_MONTH")
    if y and m:
        return int(y), int(m)
    return next_month_to_load()
 
 
def is_published(url):
    """BTS returns 404 for months it has not released yet."""
    resp = requests.head(url, allow_redirects=True, timeout=60)
    return resp.status_code == 200
 
 
def download_csv(url):
    """Download the zip and return the single CSV inside it as bytes."""
    log.info("downloading %s", url)
    resp = requests.get(url, timeout=900)
    resp.raise_for_status()
 
    with zipfile.ZipFile(io.BytesIO(resp.content)) as zf:
        names = [n for n in zf.namelist() if n.lower().endswith(".csv")]
        if len(names) != 1:
            raise RuntimeError(f"expected exactly one CSV in the archive, found: {names}")
        log.info("extracting %s", names[0])
        return zf.read(names[0])
 
 
def upload_to_gcs(csv_bytes, year, month):
    """Gzip the CSV and stage it in the Bronze bucket."""
    import gzip
 
    blob_path = f"{year}/ontime_{year}_{month:02d}.csv.gz"
    blob = gcs.bucket(BUCKET).blob(blob_path)
 
    buf = io.BytesIO()
    with gzip.GzipFile(fileobj=buf, mode="wb") as gz:
        gz.write(csv_bytes)
    buf.seek(0)
 
    blob.upload_from_file(buf, content_type="application/gzip")
    uri = f"gs://{BUCKET}/{blob_path}"
    log.info("staged %s", uri)
    return uri
 
 
def delete_existing(year, month):
    """Remove any rows for this month so a re-run cannot duplicate data."""
    start = date(year, month, 1)
    end = date(year + 1, 1, 1) if month == 12 else date(year, month + 1, 1)
    query = f"""
        DELETE FROM `{PROJECT}.{RAW_TABLE}`
        WHERE {DATE_COLUMN} >= '{start}' AND {DATE_COLUMN} < '{end}'
    """
    job = bq.query(query)
    job.result()
    log.info("cleared existing rows for %s-%02d", year, month)
 
 
def load_to_bronze(gcs_uri):
    """Append the staged file using the destination table's existing schema."""
    config = bigquery.LoadJobConfig(
        source_format=bigquery.SourceFormat.CSV,
        skip_leading_rows=1,
        allow_quoted_newlines=True,
        write_disposition=bigquery.WriteDisposition.WRITE_APPEND,
        autodetect=False,
    )
    job = bq.load_table_from_uri(gcs_uri, f"{PROJECT}.{RAW_TABLE}", job_config=config)
    job.result()
    log.info("loaded %s rows", job.output_rows)
    return job.output_rows
 
 
def validate(year, month, loaded_rows):
    """Compare against the same month a year earlier; warn or fail if way off."""
    query = f"""
        SELECT COUNT(*) AS c
        FROM `{PROJECT}.{RAW_TABLE}`
        WHERE EXTRACT(YEAR FROM {DATE_COLUMN}) = {year - 1}
          AND EXTRACT(MONTH FROM {DATE_COLUMN}) = {month}
    """
    prior = list(bq.query(query).result())[0].c
 
    if prior == 0:
        log.warning("no prior-year baseline for %s-%02d; skipping count validation", year, month)
        return
 
    drift = abs(loaded_rows - prior) / prior
    log.info("loaded %s vs %s a year earlier (%.1f%% drift)", loaded_rows, prior, drift * 100)
    if drift > COUNT_TOLERANCE:
        raise RuntimeError(
            f"row count for {year}-{month:02d} is {drift:.1%} away from the prior year "
            f"({loaded_rows} vs {prior}) - investigate before trusting this load"
        )
 
 
def main():
    year, month = resolve_target()
    url = URL_TEMPLATE.format(year=year, month=month)
    log.info("target month: %s-%02d", year, month)
 
    if not is_published(url):
        log.info("BTS has not published %s-%02d yet; nothing to do", year, month)
        return 0
 
    csv_bytes = download_csv(url)
    gcs_uri = upload_to_gcs(csv_bytes, year, month)
    delete_existing(year, month)
    loaded = load_to_bronze(gcs_uri)
    validate(year, month, loaded)
 
    log.info("ingestion complete for %s-%02d", year, month)
    return 0
 
 
if __name__ == "__main__":
    sys.exit(main())