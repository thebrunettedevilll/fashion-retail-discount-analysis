CREATE TABLE products (
    product_id INTEGER PRIMARY KEY,
    category TEXT,
    sub_category TEXT,
	description_pt TEXT,
	description_de TEXT,
	description_fr TEXT,
	description_es TEXT,
	description_en TEXT,
	description_zh TEXT,
	color TEXT,
	sizes VARCHAR(100),
	production_cost NUMERIC(10,2)
);

SELECT *
FROM products
LIMIT 10;

SELECT COUNT(*) AS total_products
FROM products;

SELECT DISTINCT category AS product_categories
FROM products;

SELECT category,
	COUNT(*) AS quantity_products_categories,
	ROUND(COUNT(*) * 100.0 / 
	(SELECT COUNT(*) FROM products), 2) AS percentage
FROM products
GROUP BY category
ORDER BY quantity_products_categories DESC;

SELECT MIN(production_cost) AS min_cost,
		MAX(production_cost) AS max_cost,
		ROUND(AVG(production_cost), 2) AS avg_cost
FROM products;

SELECT category,
       MIN(production_cost) AS min_cost,
       MAX(production_cost) AS max_cost,
       ROUND(AVG(production_cost), 2) AS avg_cost
FROM products
GROUP BY category
ORDER BY min_cost DESC,
		max_cost DESC,
		avg_cost DESC;

SELECT ROUND(AVG(production_cost), 2) AS avg_cost,
		ROUND(STDDEV_POP(production_cost), 2) AS std_dev,
		ROUND(VAR_POP(production_cost), 2) AS variance
FROM products;

SELECT ROUND(
    STDDEV_POP(production_cost) /
    AVG(production_cost) * 100
, 2) AS coefficient_of_variation
FROM products;

SELECT category,
       ROUND(AVG(production_cost), 2) AS avg_cost,
       ROUND(STDDEV_POP(production_cost), 2) AS std_dev,
       ROUND(VAR_POP(production_cost), 2) AS variance,
       ROUND(
           STDDEV_POP(production_cost) /
           AVG(production_cost) * 100,
           2
       ) AS coefficient_of_variation
FROM products
GROUP BY category
ORDER BY coefficient_of_variation DESC;

SELECT ROUND(
           PERCENTILE_CONT(0.25)
           WITHIN GROUP (ORDER BY production_cost)::NUMERIC,
           2
       ) AS q1,
       ROUND(
           PERCENTILE_CONT(0.50)
           WITHIN GROUP (ORDER BY production_cost)::NUMERIC,
           2
       ) AS median_cost,
       ROUND(
           PERCENTILE_CONT(0.75)
           WITHIN GROUP (ORDER BY production_cost)::NUMERIC,
           2
       ) AS q3
FROM products;

WITH quartiles AS (
    SELECT
        PERCENTILE_CONT(0.25)
        WITHIN GROUP (ORDER BY production_cost) AS q1,
        PERCENTILE_CONT(0.75)
        WITHIN GROUP (ORDER BY production_cost) AS q3
    FROM products
)
SELECT q1,
       q3,
       ROUND((q3 - q1)::NUMERIC, 2) AS iqr
FROM quartiles;

SELECT COUNT(*) AS total_outliers
FROM products
WHERE production_cost > 40.725;

SELECT category,
       sub_category,
       COUNT(*) AS total_outliers
FROM products
WHERE production_cost > 40.725
GROUP BY category, sub_category
ORDER BY total_outliers DESC;

SELECT COUNT(*) - COUNT(product_id) AS missing_id,
       COUNT(*) - COUNT(category) AS missing_category,
       COUNT(*) - COUNT(sub_category) AS missing_subcategory,
       COUNT(*) - COUNT(color) AS missing_color,
       COUNT(*) - COUNT(sizes) AS missing_sizes,
       COUNT(*) - COUNT(production_cost) AS missing_cost
FROM products;

SELECT product_id,
       COUNT(*) AS duplicate_count
FROM products
GROUP BY product_id
HAVING COUNT(*) > 1;

ALTER TABLE discounts
DROP COLUMN discount_percentage;