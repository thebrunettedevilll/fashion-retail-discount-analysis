-- 1. Joining transactions and products

SELECT t.invoice_id,
       t.product_id,
       t.customer_id,
       t.size,
       t.color,
       t.unit_price,
       t.quantity,
       t.transaction_date,
       t.discount,
       t.line_total,
       p.category,
       p.sub_category,
       p.production_cost
FROM transactions_source t
LEFT JOIN products p
    ON t.product_id = p.product_id
LIMIT 10;

-- 2. Joining transactions, products and stores
SELECT t.invoice_id,
       t.product_id,
       t.customer_id,
       t.size,
       t.color,
       t.unit_price,
       t.quantity,
       t.transaction_date,
       t.discount,
       t.line_total,
       p.category,
       p.sub_category,
       p.production_cost,
       t.store_id,
       s.country,
       s.city,
       s.store_name
FROM transactions_source t
LEFT JOIN products p
    ON t.product_id = p.product_id
LEFT JOIN stores s
    ON t.store_id = s.store_id
WHERE s.country = 'United States'
LIMIT 10;

-- 3. Data Validation After JOIN

SELECT COUNT(*) AS total_records,
       COUNT(*) - COUNT(p.product_id) AS missing_products,
       COUNT(*) - COUNT(p.production_cost) AS missing_cost
FROM transactions_source t
LEFT JOIN products p
    ON t.product_id = p.product_id
LEFT JOIN stores s
    ON t.store_id = s.store_id
WHERE s.country = 'United States';

-- 4.1. Calculating Net Quantity

SELECT t.invoice_id,
       t.transaction_type,
       t.quantity,
       CASE
           WHEN t.transaction_type = 'Sale' THEN t.quantity
           WHEN t.transaction_type = 'Return' THEN -t.quantity
       END AS net_quantity
FROM transactions_source t
WHERE t.transaction_type = 'Return'
LIMIT 20;

SELECT t.invoice_id,
       t.transaction_type,
       t.quantity,
       CASE
           WHEN t.transaction_type = 'Sale' THEN t.quantity
           WHEN t.transaction_type = 'Return' THEN -t.quantity
       END AS net_quantity,
       t.line_total AS net_revenue
FROM transactions_source t
LIMIT 20;

-- 4.3. Calculating Total Production Cost

SELECT t.invoice_id,
       t.transaction_type,
       t.quantity,
       p.production_cost,
       CASE
           WHEN t.transaction_type = 'Sale' THEN p.production_cost * t.quantity
           WHEN t.transaction_type = 'Return' THEN -(p.production_cost * t.quantity)
       END AS total_production_cost
FROM transactions_source t
LEFT JOIN products p
    ON t.product_id = p.product_id
LIMIT 20;

-- 4.4. Calculating Estimated Gross Profit

WITH financial_data AS (
    SELECT t.invoice_id,
           t.transaction_type,
           t.line_total AS net_revenue,
           CASE
               WHEN t.transaction_type = 'Sale'
                   THEN p.production_cost * t.quantity
               WHEN t.transaction_type = 'Return'
                   THEN -(p.production_cost * t.quantity)
           END AS total_production_cost
    FROM transactions_source t
    LEFT JOIN products p
        ON t.product_id = p.product_id
)
SELECT *,
       net_revenue - total_production_cost AS estimated_gross_profit
FROM financial_data
LIMIT 20;

-- 4.5. Calculating Gross Profit Margin

WITH financial_data AS (
    SELECT t.invoice_id,
           t.transaction_type,
           t.line_total AS net_revenue,
           CASE
               WHEN t.transaction_type = 'Sale'
                   THEN p.production_cost * t.quantity
               WHEN t.transaction_type = 'Return'
                   THEN -(p.production_cost * t.quantity)
           END AS total_production_cost
    FROM transactions_source t
    LEFT JOIN products p
        ON t.product_id = p.product_id
    JOIN stores s
        ON t.store_id = s.store_id
    WHERE s.country = 'United States'
),
profit_data AS (
    SELECT *,
           net_revenue - total_production_cost
               AS estimated_gross_profit
    FROM financial_data
)
SELECT *,
       ROUND(
           estimated_gross_profit / NULLIF(net_revenue, 0) * 100,
           2
       ) AS gross_profit_margin
FROM profit_data
LIMIT 20;

-- 4.6. Discount Status Classification

SELECT t.invoice_id,
       t.transaction_type,
       t.discount,
       CASE
           WHEN t.transaction_type = 'Return' THEN 'Return'
           WHEN t.discount > 0 THEN 'Discounted'
           WHEN t.discount = 0 THEN 'Regular Price'
           ELSE 'Unknown'
       END AS discount_status
FROM transactions_source t
LIMIT 20;

-- 5. Creating an Analytical View

CREATE VIEW us_sales_analysis AS

-- 5.1. Base Data Integration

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

-- 5.2. Calculating Net Quantity and Net Revenue

financial_data AS (
    SELECT *,
           CASE
               WHEN transaction_type = 'Sale' THEN quantity
               WHEN transaction_type = 'Return' THEN -quantity
           END AS net_quantity,
           line_total AS net_revenue
    FROM base_data
),

-- 5.3. Calculating Total Production Cost

cost_data AS (
    SELECT *,
           net_quantity * production_cost
               AS total_production_cost
    FROM financial_data
),

-- 5.4. Calculating Estimated Gross Profit

profit_data AS (
    SELECT *,
           net_revenue - total_production_cost
               AS estimated_gross_profit
    FROM cost_data
)

-- 5.5. Calculating Gross Profit Margin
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

-- 6.1. Preview Analytical View

SELECT *
FROM us_sales_analysis
LIMIT 20;

-- 6.2. Validate Financial Metrics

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

CREATE VIEW us_stores AS
SELECT store_id,
       city,
       store_name
FROM stores
WHERE country = 'United States';

SELECT *
FROM us_stores;

-- 7.1. Sales Performance by Discount Status

SELECT discount_status,
       COUNT(*) AS total_records,
       SUM(net_quantity) AS total_quantity,
       SUM(net_revenue) AS total_revenue
FROM us_sales_analysis
WHERE transaction_type = 'Sale'
GROUP BY discount_status
ORDER BY total_revenue DESC;

-- 7.2. Profitability by Discount Status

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

WITH profit_per_unit AS (
    SELECT discount_status,
           SUM(estimated_gross_profit) /
           NULLIF(SUM(net_quantity), 0)
               AS avg_profit_per_unit
    FROM us_sales_analysis
    WHERE transaction_type = 'Sale'
    GROUP BY discount_status
)
SELECT *
FROM profit_per_unit;

-- 7.3. Break-Even Sales Volume Analysis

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
FROM profit_comparison;

-- 7.4. Daily Sales Performance

SELECT transaction_date::DATE AS sales_date,
       discount_status,
       SUM(net_quantity) AS daily_quantity,
       SUM(net_revenue) AS daily_revenue,
       SUM(estimated_gross_profit) AS daily_profit
FROM us_sales_analysis
WHERE transaction_type = 'Sale'
GROUP BY sales_date, discount_status
ORDER BY sales_date ASC
LIMIT 20;

-- 7.5. Average Daily Sales Performance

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

SELECT transaction_date::DATE AS sales_date,
       COUNT(DISTINCT discount_status) AS status_count
FROM us_sales_analysis
WHERE transaction_type = 'Sale'
  AND discount_status IN ('Regular Price', 'Discounted')
GROUP BY sales_date
HAVING COUNT(DISTINCT discount_status) = 2
ORDER BY sales_date;

WITH common_days AS (
    SELECT transaction_date::DATE AS sales_date
    FROM us_sales_analysis
    WHERE transaction_type = 'Sale'
      AND discount_status IN ('Regular Price', 'Discounted')
    GROUP BY sales_date
    HAVING COUNT(DISTINCT discount_status) = 2
)
SELECT COUNT(*) AS total_common_days
FROM common_days;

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

WITH discount_only_days AS (
    SELECT transaction_date::DATE AS sales_date
    FROM us_sales_analysis
    WHERE transaction_type = 'Sale'
    GROUP BY transaction_date::DATE
    HAVING COUNT(*) FILTER (
        WHERE discount_status = 'Regular Price'
    ) = 0
    AND COUNT(*) FILTER (
        WHERE discount_status = 'Discounted'
    ) > 0
)
SELECT DISTINCT
       d.sales_date,
       c.description,
       c.discount * 100 AS discount_percent
FROM discount_only_days d
LEFT JOIN discounts c
    ON d.sales_date BETWEEN c.start_date AND c.end_date
ORDER BY d.sales_date;

WITH discount_only_days AS (
    SELECT transaction_date::DATE AS sales_date
    FROM us_sales_analysis
    WHERE transaction_type = 'Sale'
    GROUP BY transaction_date::DATE
    HAVING COUNT(*) FILTER (
        WHERE discount_status = 'Regular Price'
    ) = 0
    AND COUNT(*) FILTER (
        WHERE discount_status = 'Discounted'
    ) > 0
),
campaigns AS (
    SELECT DISTINCT start_date,
                    end_date,
                    description,
                    discount
    FROM discounts
)
SELECT c.description,
       COUNT(DISTINCT d.sales_date) AS total_days,
       SUM(a.net_quantity) AS total_quantity,
       ROUND(SUM(a.net_revenue), 2) AS total_revenue,
       ROUND(SUM(a.estimated_gross_profit), 2)
           AS total_gross_profit,
       ROUND(
           SUM(a.estimated_gross_profit) /
           NULLIF(SUM(a.net_revenue), 0) * 100,
           2
       ) AS gross_profit_margin
FROM us_sales_analysis a
INNER JOIN discount_only_days d
    ON a.transaction_date::DATE = d.sales_date
INNER JOIN campaigns c
    ON d.sales_date BETWEEN c.start_date AND c.end_date
WHERE a.transaction_type = 'Sale'
  AND a.discount_status = 'Discounted'
GROUP BY c.description
ORDER BY total_revenue DESC;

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

WITH product_prices AS (
    SELECT product_id,
           category,
           sub_category,
           AVG(CASE WHEN discount = 0.40
               THEN unit_price END) AS original_price_40,
           AVG(CASE WHEN discount = 0.50
               THEN unit_price END) AS original_price_50,
           AVG(CASE WHEN discount = 0.40
               THEN line_total / quantity END) AS final_price_40,
           AVG(CASE WHEN discount = 0.50
               THEN line_total / quantity END) AS final_price_50
    FROM us_sales_analysis
    WHERE transaction_type = 'Sale'
      AND discount IN (0.40, 0.50)
    GROUP BY product_id, category, sub_category
)
SELECT *,
       ROUND(final_price_50 - final_price_40, 2)
           AS price_difference
FROM product_prices
WHERE final_price_40 IS NOT NULL
  AND final_price_50 IS NOT NULL
ORDER BY price_difference DESC;

-- 7.13.1. Preparing Campaign Data

SELECT DISTINCT
       description,
       start_date,
       end_date,
       discount * 100 AS discount_percent,
       start_date - 7 AS before_start,
       end_date + 7 AS after_end
FROM discounts
WHERE end_date >= '2023-01-01'
  AND start_date <= '2025-03-18'
ORDER BY start_date;

-- 7.13.2. Creating a Campaign Calendar

CREATE VIEW campaign_calendar AS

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

-- 7.13.3. Final Analytical Dataset

CREATE VIEW final_sales_analysis AS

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