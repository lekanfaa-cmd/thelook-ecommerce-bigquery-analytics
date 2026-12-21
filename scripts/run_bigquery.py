"""Run every query in sql/ on Google BigQuery and save the results to results/*.csv.

Usage:
    gcloud auth application-default login
    python scripts/run_bigquery.py --project YOUR_GCP_PROJECT_ID           # run all
    python scripts/run_bigquery.py --project YOUR_GCP_PROJECT_ID --dry-run # cost check only

The data is the public dataset bigquery-public-data.thelook_ecommerce, so the
free BigQuery sandbox is enough. --dry-run reports how many bytes each query
would scan without running it.
"""
import argparse
from pathlib import Path

from google.cloud import bigquery

ROOT = Path(__file__).resolve().parents[1]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--project", required=True, help="GCP project that is billed (sandbox is fine)")
    parser.add_argument("--dry-run", action="store_true", help="estimate bytes scanned only")
    args = parser.parse_args()

    client = bigquery.Client(project=args.project)
    out_dir = ROOT / "results"
    out_dir.mkdir(exist_ok=True)
    total_bytes = 0

    for sql_file in sorted((ROOT / "sql").glob("*.sql")):
        config = bigquery.QueryJobConfig(dry_run=args.dry_run, use_query_cache=not args.dry_run)
        job = client.query(sql_file.read_text(), job_config=config)
        if args.dry_run:
            scanned = job.total_bytes_processed
        else:
            df = job.result().to_dataframe()
            df.to_csv(out_dir / f"{sql_file.stem}.csv", index=False)
            scanned = job.total_bytes_billed or 0
        total_bytes += scanned
        print(f"{sql_file.name:<36} {scanned / 1e6:>9.1f} MB"
              + ("" if args.dry_run else f"   -> results/{sql_file.stem}.csv ({len(df)} rows)"))

    print(f"{'TOTAL':<36} {total_bytes / 1e6:>9.1f} MB")


if __name__ == "__main__":
    main()
