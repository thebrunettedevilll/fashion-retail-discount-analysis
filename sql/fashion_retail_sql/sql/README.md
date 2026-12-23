# Do Discounts Really Pay Off? | PostgreSQL analysis

This folder prepares US retail transactions for the Python analysis and Power BI report. The source is the synthetic Global Fashion Retail Sales dataset. Raw CSVs and database credentials are excluded.

## Run order

Use a fresh PostgreSQL database for a full build. In pgAdmin, open each script in the Query Tool and execute the whole file. Stop on errors.

1. Run `00_schema.sql` once. Skip this step and the imports if the four populated tables already exist in public with compatible columns.
2. Import each CSV once into products, stores, discounts and transactions_source. Match the column order in 00, enable the CSV header, preserve nulls for unrestricted campaign scope and use fractional discounts (0.50 means 50%). A second import can double the transaction ledger.
3. Run 01 through 04 to inspect product costs, US stores, campaign scope, invoice keys, currencies and refund discrepancies. Investigate missing keys, invalid dates or amounts and unexpected currencies before proceeding.
4. Run 05 in a test copy first. It creates or replaces us_stores, us_sales_analysis, campaign_calendar and final_sales_analysis in dependency order. It also reports financial checks and discount comparisons. Replacing views changes what downstream clients see.
5. Check that rows_match and revenue_matches are true. Missing costs, non-USD lines and missing net units should all be zero. Compare the output against the project snapshot below before refreshing downstream reports.

## Project snapshot

These are reference values from the original project. The full source data was unavailable for the revised SQL test.

| Check | Expected |
|---|---:|
| Global source lines | 6,416,827 |
| US stores | 5 |
| US lines including returns | 1,687,764 |
| Net units | 1,660,169 |
| Net revenue | $75,023,511.70 |
| Net production cost | $28,865,810.19 |
| Estimated gross profit | $46,157,701.51 |
| Gross margin | 61.52% |
| Matched winter products | 1,380 |

## Interpretation

- Keep each booked line. The source records positive quantities and signed amounts. Returns reverse units and estimated production cost under a recoverable inventory assumption. Some recorded return discounts disagree with the refund amount. Discount comparisons use sales only.
- Divide total profit by total revenue for aggregate margin. SQL margin outputs are on a 0–100 scale. Source discount rates are on a 0–1 scale.
- Active-day comparisons use different sets of dates. The shared-day query limits both groups to dates when both sold. Neither comparison isolates a causal effect.
- A campaign window includes seven days on each side. Overlapping windows have no attributed campaign. The date-range flag checks boundaries only. Python additionally requires product groups observed in all three periods.
- The winter check pairs January 40% and December 50% observations by product across years. Original prices average across lines. Selling prices and profit per unit use total units within each product. Each matched product has equal weight in the final averages. January is the percentage baseline.

## Smoke test

In a separate empty database run 00, tests/sample.sql, 01 through 05, then tests/check.sql. The sample replaces the CSV import for this test only. Run 05 and the check again to test repeatability. Eight input lines include one foreign sale and two identical US returns in an overlapping window. Expect seven US lines, four net units, $44 revenue and $24 gross profit.
