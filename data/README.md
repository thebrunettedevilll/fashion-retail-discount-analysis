# Data sources and refresh guide

The project uses the synthetic **Global Fashion Retail Sales** dataset by Ric G. on Kaggle. Obtain the source files from the publisher and review the current license before redistributing any data. Raw files are excluded from this repository.

## PostgreSQL inputs

Create the tables with [00_schema.sql](../sql/00_schema.sql) in a fresh database. Use the column order in that script when mapping each CSV. Load the transaction file once.

| Source | Destination | What to check |
|---|---|---|
| Products | products | Unique product IDs and production costs |
| Stores | stores | Unique store IDs and five US locations |
| Discounts | discounts | Fractional rates, inclusive dates and null scope fields |
| Transactions | transactions_source | 6,416,827 global lines in the reference snapshot |

Follow the [SQL run order](../sql/README.md). The reference analysis uses 1,598,463 US sales lines and 89,301 returns. Preserve repeated refund lines unless a separate identifier proves duplication.

## Power BI inputs

Import public.final_sales_analysis, products and us_stores. The Power BI date table is calculated in the report. Section 12 of the notebook prepares these additional files under the kernel's exports directory by default.

| File | Grain | Reference rows |
|---|---|---:|
| campaign_performance.csv | Campaign name and start date | 12 |
| pricing_comparison.csv | Product | 1,380 |
| pricing_evolution.csv | Campaign year and product | 1,348 |

Keep the campaign summary disconnected and use its own year, campaign and discount filters. Filter both pricing tables from the products dimension by product ID. Use single-direction relationships. Format percentage fields in these exports as percentages without multiplying them by 100.

Use local database credentials and update source paths on your own machine. The PBIX can contain imported data and local connection details. Review it before sharing.
