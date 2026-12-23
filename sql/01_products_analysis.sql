SET search_path TO public;

-- Product mix and cost dispersion. Missing costs are reported separately.
SELECT category,
       COUNT(*) AS products,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS share_pct
FROM products
GROUP BY category
ORDER BY products DESC, category;

SELECT CASE WHEN GROUPING(category) = 1 THEN 'All categories' ELSE category END AS category,
       MIN(production_cost) AS min_cost,
       MAX(production_cost) AS max_cost,
       ROUND(AVG(production_cost), 2) AS avg_cost,
       ROUND(STDDEV_POP(production_cost), 2) AS std_dev,
       ROUND(VAR_POP(production_cost), 2) AS variance,
       ROUND(100 * STDDEV_POP(production_cost) / NULLIF(AVG(production_cost), 0), 2) AS cv_pct
FROM products
GROUP BY GROUPING SETS ((), (category))
ORDER BY category;

-- Recompute both Tukey fences on each run. Flag unusual costs without removing rows.
WITH stats AS (
    SELECT percentile_cont(0.25) WITHIN GROUP (ORDER BY production_cost) AS q1,
           percentile_cont(0.50) WITHIN GROUP (ORDER BY production_cost) AS median_cost,
           percentile_cont(0.75) WITHIN GROUP (ORDER BY production_cost) AS q3
    FROM products
), fences AS (
    SELECT *, q3 - q1 AS iqr FROM stats
)
SELECT category, sub_category, q1, median_cost, q3, iqr,
       COUNT(*) FILTER (WHERE production_cost < q1 - 1.5 * iqr) AS low_cost_flags,
       COUNT(*) FILTER (WHERE production_cost > q3 + 1.5 * iqr) AS high_cost_flags
FROM products CROSS JOIN fences
GROUP BY q1, median_cost, q3, iqr, GROUPING SETS ((), (category, sub_category))
ORDER BY GROUPING(category) DESC, high_cost_flags DESC, category, sub_category;

SELECT COUNT(*) - COUNT(product_id) AS missing_id,
       COUNT(*) - COUNT(category) AS missing_category,
       COUNT(*) - COUNT(sub_category) AS missing_subcategory,
       COUNT(*) - COUNT(color) AS missing_color,
       COUNT(*) - COUNT(sizes) AS missing_sizes,
       COUNT(*) - COUNT(production_cost) AS missing_cost
FROM products;
