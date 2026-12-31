"""
EFAP — Bronze Layer: Bulk Flight Data Downloader
-------------------------------------------------
Downloads monthly On-Time Performance files from the BTS (Bureau of
Transportation Statistics) for a range of years.

Files are saved to a local folder first. convert_to_csv_gz.py then turns
them into .csv.gz files that BigQuery can load from Cloud Storage.

HOW TO RUN:
  1. Make sure Python is installed.
  2. Install the one library this needs:  pip install requests
  3. Run it:  python download_flight_data.py

It saves all files into a folder called "bronze_raw" next to this script.
If you stop it and run it again, it skips files already downloaded — so
it's safe to resume.
"""

import os
import time
import requests

# ---------------------------------------------------------------------
# SETTINGS — change these if you want a different range
# ---------------------------------------------------------------------
START_YEAR = 2021          # first year to download
END_YEAR = 2025            # last year to download (2025 = last full year)
OUTPUT_FOLDER = "bronze_raw"
MAX_RETRIES = 5            # how many times to retry a failed download
# ---------------------------------------------------------------------

# The BTS file address pattern. {year} and {month} get filled in below.
URL_TEMPLATE = (
    "https://transtats.bts.gov/PREZIP/"
    "On_Time_Reporting_Carrier_On_Time_Performance_1987_present_{year}_{month}.zip"
)


def download_one_month(year, month):
    """Download a single month's file, retrying with longer waits if it fails."""
    url = URL_TEMPLATE.format(year=year, month=month)
    filename = f"flights_{year}_{month:02d}.zip"
    filepath = os.path.join(OUTPUT_FOLDER, filename)

    # Skip if we already have this file (lets you resume safely)
    if os.path.exists(filepath):
        print(f"  [skip] {filename} already downloaded")
        return True

    # Try up to MAX_RETRIES times. Each failure waits longer (exponential backoff).
    for attempt in range(1, MAX_RETRIES + 1):
        try:
            print(f"  [get ] {filename} (attempt {attempt})...", end=" ", flush=True)
            response = requests.get(url, timeout=120)
            response.raise_for_status()  # raises an error if the download failed

            with open(filepath, "wb") as f:
                f.write(response.content)

            size_mb = len(response.content) / 1_000_000
            print(f"done ({size_mb:.1f} MB)")
            return True

        except Exception as error:
            wait = 2 ** attempt  # 2, 4, 8, 16, 32 seconds
            print(f"failed ({error}). Waiting {wait}s...")
            time.sleep(wait)

    print(f"  [FAIL] Gave up on {filename} after {MAX_RETRIES} tries")
    return False


def main():
    # Make the output folder if it doesn't exist yet
    os.makedirs(OUTPUT_FOLDER, exist_ok=True)

    print(f"Downloading flight data: {START_YEAR} to {END_YEAR}")
    print(f"Saving into folder: {OUTPUT_FOLDER}/\n")

    success = 0
    failed = 0

    for year in range(START_YEAR, END_YEAR + 1):
        print(f"YEAR {year}")
        for month in range(1, 13):
            if download_one_month(year, month):
                success += 1
            else:
                failed += 1
        print()

    print("=" * 50)
    print(f"Finished. {success} files downloaded, {failed} failed.")
    print(f"Your raw data is in the '{OUTPUT_FOLDER}' folder.")


if __name__ == "__main__":
    main()