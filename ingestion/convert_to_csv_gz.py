"""
EFAP — Convert Bronze zips to BigQuery-ready .csv.gz
----------------------------------------------------
BigQuery can read .csv and .gz files, but NOT .zip files.

This script takes each .zip in your "bronze_raw" folder, pulls the CSV
out of it, and re-saves it as a compressed .csv.gz file in a new folder
called "bronze_csv_gz". Those .csv.gz files are what you'll upload to
your bucket for BigQuery to read.

Your original .zip files are left untouched (they stay as your raw archive).

HOW TO RUN:
  1. Put this file next to your "bronze_raw" folder.
  2. Run it:  python convert_to_csv_gz.py

It streams each file in small pieces, so it won't eat up your memory even
though the CSVs are large. If you stop it and run again, it skips files
already converted — safe to resume.
"""

import os
import zipfile
import gzip
import shutil

# ---------------------------------------------------------------------
# SETTINGS
# ---------------------------------------------------------------------
INPUT_FOLDER = "bronze_raw"        # where your .zip files are
OUTPUT_FOLDER = "bronze_csv_gz"    # where the .csv.gz files will go
# ---------------------------------------------------------------------


def convert_one(zip_filename):
    """Take one .zip, extract the CSV inside, save it as .csv.gz."""
    zip_path = os.path.join(INPUT_FOLDER, zip_filename)

    # Output name: flights_2021_01.zip  ->  flights_2021_01.csv.gz
    base_name = zip_filename.replace(".zip", "")
    out_path = os.path.join(OUTPUT_FOLDER, base_name + ".csv.gz")

    # Skip if already converted (lets you resume safely)
    if os.path.exists(out_path):
        print(f"  [skip] {base_name}.csv.gz already exists")
        return True

    try:
        with zipfile.ZipFile(zip_path) as zip_file:
            # A BTS zip contains the CSV plus a readme. Find the CSV.
            csv_names = [n for n in zip_file.namelist() if n.lower().endswith(".csv")]
            if not csv_names:
                print(f"  [WARN] no CSV found inside {zip_filename}, skipping")
                return False
            csv_inside = csv_names[0]

            # Stream the CSV out of the zip and straight into a .gz file,
            # in small chunks, so memory stays low even for big files.
            with zip_file.open(csv_inside) as source:
                with gzip.open(out_path, "wb", compresslevel=6) as target:
                    shutil.copyfileobj(source, target, length=1024 * 1024)  # 1 MB chunks

        size_mb = os.path.getsize(out_path) / 1_000_000
        print(f"  [done] {base_name}.csv.gz ({size_mb:.1f} MB)")
        return True

    except Exception as error:
        print(f"  [FAIL] {zip_filename}: {error}")
        # Remove a half-written file if something went wrong
        if os.path.exists(out_path):
            os.remove(out_path)
        return False


def main():
    if not os.path.isdir(INPUT_FOLDER):
        print(f"Could not find the '{INPUT_FOLDER}' folder.")
        print("Make sure this script sits right next to it and try again.")
        return

    os.makedirs(OUTPUT_FOLDER, exist_ok=True)

    zip_files = sorted(f for f in os.listdir(INPUT_FOLDER) if f.lower().endswith(".zip"))
    print(f"Found {len(zip_files)} zip files in '{INPUT_FOLDER}'")
    print(f"Saving .csv.gz files into '{OUTPUT_FOLDER}'\n")

    done = 0
    failed = 0
    for i, zip_filename in enumerate(zip_files, start=1):
        print(f"[{i}/{len(zip_files)}] {zip_filename}")
        if convert_one(zip_filename):
            done += 1
        else:
            failed += 1

    print("\n" + "=" * 50)
    print(f"Finished. {done} converted, {failed} failed.")
    print(f"Your BigQuery-ready files are in the '{OUTPUT_FOLDER}' folder.")


if __name__ == "__main__":
    main()