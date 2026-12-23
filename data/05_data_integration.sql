SET search_path TO public;

-- Build dependencies first. Return costs reverse on the assumption of recoverable inventory.
BEGIN;
CREATE OR REPLACE VIEW us_stores AS
SELECT store_id,
       city,
       store_name
FROM stores
WHERE country = 'United States';

CREATE OR REPLACE VIEW us_sales_analysis AS

-- Base Data Integration

WITH base_data AS (
    SELECT t.invoice_id,
           t.line,
           t.customer_id,
           t.product_id,
           t.transaction_date,
           t.transaction_type,
           t.quantity,
           t.unit_price,
           t.discount,
           t.line_total,
           t.currency,
           t.store_id,
           p.category,
           p.sub_category,
           p.production_cost,
           s.city,
           s.store_name
    FROM transactions_source t
    LEFT JOIN products p
        ON t.product_id = p.product_id
    INNER JOIN us_stores s
        ON t.store_id = s.store_id
),

-- Calculating Net Quantity and Net Revenue

financial_data AS (
    SELECT *,
           CASE
               WHEN transaction_type = 'Sale' THEN quantity
               WHEN transaction_type = 'Return' THEN -quantity
           END AS net_quantity,
           line_total AS net_revenue
    FROM base_data
),

-- Calculating Total Production Cost

cost_data AS (
    SELECT *,
           net_quantity * production_cost
               AS total_production_cost
    FROM financial_data
),

-- Calculating Estimated Gross Profit

profit_data AS (
    SELECT *,
           net_revenue - total_production_cost
               AS estimated_gross_profit
    FROM cost_data
)

-- Calculating Gross Profit Margin
-- and Discount Status Classification

SELECT *,
       ROUND(
           estimated_gross_profit /
           NULLIF(net_revenue, 0) * 100,
           2
       ) AS gross_profit_margin,
       CASE
           WHEN transaction_type = 'Return' THEN 'Return'
           WHEN discount > 0 THEN 'Discounted'
           WHEN discount = 0 THEN 'Regular Price'
           ELSE 'Unknown'
       END AS discount_status
FROM profit_data;

-- Null discount scope fields match all groups at that level.
-- Each period includes seven days before and after the inclusive campaign dates.
CREATE OR REPLACE VIEW campaign_calendar AS

WITH product_groups AS (
    SELECT DISTINCT category, sub_category
    FROM products
),

campaign_scope AS (
    SELECT DISTINCT
           d.description,
           d.start_date,
           d.end_date,
           d.discount,
           p.category,
           p.sub_category
    FROM discounts d
    CROSS JOIN product_groups p
    WHERE (d.category IS NULL
           OR d.category = p.category)
      AND (d.sub_category IS NULL
           OR d.sub_category = p.sub_category)
),

expanded_calendar AS (
    SELECT c.*,
           g.day::DATE AS calendar_date,
           CASE
               WHEN g.day::DATE < c.start_date
                   THEN 'Before Promotion'
               WHEN g.day::DATE > c.end_date
                   THEN 'After Promotion'
               ELSE 'During Promotion'
           END AS campaign_period
    FROM campaign_scope c
    CROSS JOIN LATERAL generate_series(
        (c.start_date - 7)::TIMESTAMP,
        (c.end_date + 7)::TIMESTAMP,
        INTERVAL '1 day'
    ) AS g(day)
)

SELECT *,
       COUNT(*) OVER (
           PARTITION BY calendar_date,
                        category,
                        sub_category
       ) AS matching_periods
FROM expanded_calendar;

-- Collapse to one row per day and product group before joining the ledger.
-- Ambiguous windows retain the transaction but suppress campaign attribution.
CREATE OR REPLACE VIEW final_sales_analysis AS

WITH calendar_summary AS (
    SELECT calendar_date,
           category,
           sub_category,
           COUNT(*) AS matching_periods,
           MAX(description) AS campaign_name,
           MAX(start_date) AS campaign_start,
           MAX(end_date) AS campaign_end,
           MAX(discount) AS campaign_discount,
           MAX(campaign_period) AS campaign_period
    FROM campaign_calendar
    GROUP BY calendar_date, category, sub_category
),

data_range AS (
    SELECT MIN(transaction_date::DATE) AS first_day,
           MAX(transaction_date::DATE) AS last_day
    FROM us_sales_analysis
)

SELECT a.*,
       a.transaction_date::DATE AS sales_date,

       CASE WHEN c.matching_periods = 1
            THEN c.campaign_name
       END AS campaign_name,

       CASE WHEN c.matching_periods = 1
            THEN c.campaign_start
       END AS campaign_start,

       CASE WHEN c.matching_periods = 1
            THEN c.campaign_end
       END AS campaign_end,

       CASE WHEN c.matching_periods = 1
            THEN c.campaign_discount
       END AS campaign_discount,

       CASE
           WHEN c.matching_periods > 1
               THEN 'Overlapping Period'
           WHEN c.matching_periods IS NULL
               THEN 'Outside Promotion'
           ELSE c.campaign_period
       END AS campaign_period,

       CASE
           WHEN c.matching_periods = 1
            AND c.campaign_start - 7 >= r.first_day
            AND c.campaign_end + 7 <= r.last_day
               THEN TRUE
           ELSE FALSE
       END AS within_data_range

FROM us_sales_analysis a

LEFT JOIN calendar_summary c
    ON a.transaction_date::DATE = c.calendar_date
    AND a.category = c.category
    AND a.sub_category = c.sub_category

CROSS JOIN data_range r;

COMMIT;

-- Reconcile against source totals. Both checks should return true.
WITH source AS (
    SELECT COUNT(*) AS n, SUM(line_total) AS revenue
    FROM transactions_source JOIN us_stores USING (store_id)
)
SELECT COUNT(*) = (SELECT n FROM source) AS rows_match,
       SUM(net_revenue) = (SELECT revenue FROM source) AS revenue_matches,
       COUNT(*) FILTER (WHERE production_cost IS NULL) AS missing_cost,
       COUNT(*) FILTER (WHERE currency IS DISTINCT FROM 'USD') AS non_usd,
       COUNT(*) FILTER (WHERE net_quantity IS NULL) AS missing_net_units
FROM final_sales_analysis;

SELECT COUNT(*) AS total_records,
       SUM(net_quantity) AS net_quantity,
       ROUND(SUM(net_revenue), 2) AS net_revenue,
       ROUND(SUM(estimated_gross_profit), 2)
           AS gross_profit
FROM final_sales_analysis;

SELECT campaign_period,
       COUNT(*) AS total_records,
       COUNT(DISTINCT sales_date) AS active_days
FROM final_sales_analysis
WHERE transaction_type = 'Sale'
GROUP BY campaign_period
ORDER BY total_records DESC;

-- Validate Financial Metrics

SELECT COUNT(*) AS total_records,
       SUM(net_quantity) AS total_net_quantity,
       ROUND(SUM(net_revenue), 2) AS total_net_revenue,
       ROUND(SUM(total_production_cost), 2)
           AS total_production_cost,
       ROUND(SUM(estimated_gross_profit), 2)
           AS total_gross_profit,
       ROUND(
           SUM(estimated_gross_profit) /
           NULLIF(SUM(net_revenue), 0) * 100,
           2
       ) AS overall_gross_profit_margin
FROM us_sales_analysis;

-- All discount comparisons below use sales only.
-- Profitability by Discount Status

SELECT discount_status,
       COUNT(*) AS total_records,
       SUM(net_quantity) AS total_quantity,
       SUM(net_revenue) AS total_revenue,
       SUM(total_production_cost) AS total_cost,
       SUM(estimated_gross_profit) AS total_gross_profit,
       ROUND(
           SUM(estimated_gross_profit) /
           NULLIF(SUM(net_revenue), 0) * 100,
           2
       ) AS gross_profit_margin
FROM us_sales_analysis
WHERE transaction_type = 'Sale'
GROUP BY discount_status
ORDER BY total_revenue DESC;

-- Break-Even Sales Volume Analysis

WITH profit_per_unit AS (
    SELECT discount_status,
           SUM(estimated_gross_profit) /
           NULLIF(SUM(net_quantity), 0)
               AS avg_profit_per_unit
    FROM us_sales_analysis
    WHERE transaction_type = 'Sale'
    GROUP BY discount_status
),
profit_comparison AS (
    SELECT
        MAX(CASE WHEN discount_status = 'Regular Price'
            THEN avg_profit_per_unit END) AS regular_profit,

        MAX(CASE WHEN discount_status = 'Discounted'
            THEN avg_profit_per_unit END) AS discounted_profit
    FROM profit_per_unit
)
SELECT ROUND(regular_profit, 2) AS regular_profit,
       ROUND(discounted_profit, 2) AS discounted_profit,

       ROUND(
           regular_profit / NULLIF(discounted_profit, 0),
           2
       ) AS required_sales_multiplier,

       ROUND(
           (regular_profit / NULLIF(discounted_profit, 0) - 1)
           * 100, 2
       ) AS required_sales_increase_percent
FROM profit_comparison
WHERE regular_profit > 0 AND discounted_profit > 0;

-- Compare each status on its own active days, then on shared dates only.
-- Average Daily Sales Performance

WITH daily_sales AS (
    SELECT transaction_date::DATE AS sales_date,
           discount_status,
           SUM(net_quantity) AS daily_quantity,
           SUM(net_revenue) AS daily_revenue,
           SUM(estimated_gross_profit) AS daily_profit
    FROM us_sales_analysis
    WHERE transaction_type = 'Sale'
    GROUP BY sales_date, discount_status
)
SELECT discount_status,
       COUNT(*) AS active_days,
       ROUND(AVG(daily_quantity), 2) AS avg_daily_quantity,
       ROUND(AVG(daily_revenue), 2) AS avg_daily_revenue,
       ROUND(AVG(daily_profit), 2) AS avg_daily_profit
FROM daily_sales
GROUP BY discount_status;

WITH daily_sales AS (
    SELECT transaction_date::DATE AS sales_date,
           discount_status,
           SUM(net_quantity) AS daily_quantity,
           SUM(net_revenue) AS daily_revenue,
           SUM(estimated_gross_profit) AS daily_profit
    FROM us_sales_analysis
    WHERE transaction_type = 'Sale'
      AND discount_status IN ('Regular Price', 'Discounted')
    GROUP BY sales_date, discount_status
),
common_days AS (
    SELECT sales_date
    FROM daily_sales
    GROUP BY sales_date
    HAVING COUNT(*) = 2
)
SELECT discount_status,
       COUNT(*) AS common_days,
       ROUND(AVG(daily_quantity), 2) AS avg_daily_quantity,
       ROUND(AVG(daily_revenue), 2) AS avg_daily_revenue,
       ROUND(AVG(daily_profit), 2) AS avg_daily_profit
FROM daily_sales
WHERE sales_date IN (SELECT sales_date FROM common_days)
GROUP BY discount_status;

-- Attribute only unambiguous in-scope sales on discount-only dates.
WITH daily AS (
    SELECT sales_date
    FROM us_sales_analysis a
    CROSS JOIN LATERAL (SELECT a.transaction_date::date AS sales_date) d
    WHERE transaction_type = 'Sale'
    GROUP BY sales_date
    HAVING BOOL_AND(discount_status = 'Discounted')
)
SELECT campaign_name, campaign_start, COUNT(DISTINCT sales_date) AS days,
       SUM(net_quantity) AS units, SUM(net_revenue) AS revenue,
       SUM(estimated_gross_profit) AS gross_profit
FROM final_sales_analysis JOIN daily USING (sales_date)
WHERE transaction_type = 'Sale' AND campaign_period = 'During Promotion'
  AND discount = campaign_discount
GROUP BY campaign_name, campaign_start
ORDER BY campaign_start;

-- Inspect the month and rate distribution before comparing winter prices.

SELECT discount * 100 AS discount_percent,
       SUM(net_quantity) AS total_quantity,
       SUM(net_revenue) AS total_revenue,
       SUM(estimated_gross_profit) AS total_profit,
       ROUND(
           SUM(estimated_gross_profit) /
           NULLIF(SUM(net_revenue), 0) * 100,
           2
       ) AS gross_profit_margin
FROM us_sales_analysis
WHERE transaction_type = 'Sale'
  AND discount > 0
GROUP BY discount
ORDER BY discount_percent ASC;

SELECT EXTRACT(MONTH FROM transaction_date) AS sales_month,
       discount * 100 AS discount_percent,
       SUM(net_quantity) AS total_quantity,
       SUM(net_revenue) AS total_revenue
FROM us_sales_analysis
WHERE transaction_type = 'Sale'
  AND discount > 0
GROUP BY sales_month, discount_percent
ORDER BY sales_month ASC;

SELECT discount * 100 AS discount_percent,
       category,
       sub_category,
       SUM(net_quantity) AS total_quantity,
       ROUND(AVG(production_cost), 2) AS avg_cost,
       ROUND(SUM(net_revenue), 2) AS total_revenue,
       ROUND(SUM(estimated_gross_profit), 2) AS total_profit,
       ROUND(
           SUM(estimated_gross_profit) /
           NULLIF(SUM(net_revenue), 0) * 100,
           2
       ) AS gross_profit_margin
FROM us_sales_analysis
WHERE transaction_type = 'Sale'
  AND discount IN (0.40, 0.50)
GROUP BY discount, category, sub_category
ORDER BY discount_percent ASC, total_quantity DESC;

-- Pool units within product and month group, then weight matched products equally.
WITH prices AS (
    SELECT product_id, discount, AVG(unit_price) AS original_price,
           SUM(net_revenue) / NULLIF(SUM(net_quantity), 0) AS selling_price,
           SUM(estimated_gross_profit) / NULLIF(SUM(net_quantity), 0) AS unit_profit
    FROM us_sales_analysis
    WHERE transaction_type = 'Sale'
      AND (EXTRACT(MONTH FROM transaction_date), discount) IN ((1, 0.40), (12, 0.50))
    GROUP BY product_id, discount
)
SELECT COUNT(*) AS matched_products,
       ROUND(100 * AVG(d.original_price / NULLIF(j.original_price, 0) - 1), 2) AS original_gap_pct,
       ROUND(100 * AVG(d.selling_price / NULLIF(j.selling_price, 0) - 1), 2) AS selling_gap_pct,
       ROUND(AVG(d.unit_profit), 2) AS december_profit_per_unit,
       ROUND(AVG(j.unit_profit), 2) AS january_profit_per_unit
FROM prices d JOIN prices j USING (product_id)
WHERE d.discount = 0.50 AND j.discount = 0.40;
