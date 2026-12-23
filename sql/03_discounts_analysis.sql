CREATE TABLE discounts (
    start_date DATE,
	end_date DATE,
	discount NUMERIC(3,2),
	description TEXT,
	category TEXT,
	sub_category TEXT
);
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name = 'discounts'
ORDER BY ordinal_position;

SELECT *
FROM discounts
LIMIT 10;

SELECT MIN(start_date),
		MAX(end_date)
FROM discounts;

SELECT COUNT(*) AS total_discounts
FROM discounts;

SELECT DISTINCT discount * 100 AS discount_percent
FROM discounts
ORDER BY discount_percent ASC;

SELECT MIN(discount) * 100 AS min_discount,
		MAX(discount) * 100 AS max_discount,
		ROUND(AVG(discount) * 100, 2) AS avg_discount
FROM discounts;

SELECT DISTINCT description,
		start_date,
		end_date,
		discount * 100 AS discount_percent,
		end_date - start_date + 1 AS duration_days
FROM discounts
ORDER BY duration_days DESC;

WITH unique_campaigns AS (
    SELECT DISTINCT
           description,
           start_date,
           end_date,
           discount,
           end_date - start_date + 1 AS duration_days
    FROM discounts
)
SELECT COUNT(*) AS total_campaigns,
       MIN(duration_days) AS min_duration,
       MAX(duration_days) AS max_duration,
       ROUND(AVG(duration_days), 2) AS avg_duration
FROM unique_campaigns;

WITH unique_campaigns AS (
    SELECT DISTINCT
           description,
           start_date,
           end_date,
           discount
    FROM discounts
)
SELECT EXTRACT(YEAR FROM start_date) AS campaign_year,
       COUNT(*) AS total_campaigns
FROM unique_campaigns
GROUP BY campaign_year
ORDER BY campaign_year ASC;

WITH unique_campaigns AS (
    SELECT DISTINCT
           description,
           start_date,
           end_date,
           discount
    FROM discounts
)
SELECT EXTRACT(MONTH FROM start_date) AS campaign_month,
       COUNT(*) AS total_campaigns
FROM unique_campaigns
GROUP BY campaign_month
ORDER BY campaign_month ASC;

SELECT COUNT(*) - COUNT(start_date) AS missing_start,
		COUNT(*) - COUNT(end_date) AS missing_end,
		COUNT(*) - COUNT(discount) AS missing_discount,
		COUNT(*) - COUNT(description) AS missing_description,
		COUNT(*) - COUNT(category) AS missing_category,
		COUNT(*) - COUNT(sub_category) AS missing_sub_category
FROM discounts;

SELECT *
FROM discounts
WHERE category IS NULL
   OR sub_category IS NULL;

SELECT start_date,
       end_date,
       discount,
       description,
       category,
       sub_category,
       COUNT(*) AS duplicate_count
FROM discounts
GROUP BY start_date,
       end_date,
       discount,
       description,
       category,
       sub_category
HAVING COUNT(*) > 1;

SELECT *
FROM discounts
WHERE end_date < start_date;

WITH unique_campaigns AS (
    SELECT DISTINCT
           description,
           start_date,
           end_date,
           discount
    FROM discounts
),
numbered_campaigns AS (
    SELECT *,
           ROW_NUMBER() OVER () AS campaign_id
    FROM unique_campaigns
)
SELECT a.description AS campaign_1,
       b.description AS campaign_2,
       a.start_date AS start_1,
       a.end_date AS end_1,
       b.start_date AS start_2,
       b.end_date AS end_2
FROM numbered_campaigns a
JOIN numbered_campaigns b
    ON a.start_date <= b.end_date
    AND a.end_date >= b.start_date
    AND a.campaign_id < b.campaign_id;