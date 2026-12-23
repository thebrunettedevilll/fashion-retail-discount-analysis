SET search_path TO public;

-- Check global coverage and identify the stores included in the US analysis.
SELECT COUNT(*) AS total_stores
FROM stores;

SELECT country,
       COUNT(*) AS total_stores
FROM stores
GROUP BY country
ORDER BY total_stores DESC;

SELECT store_id,
       store_name,
       country,
       city,
       number_of_employees
FROM stores
WHERE country = 'United States'
ORDER BY store_id;

SELECT COUNT(*) - COUNT(store_id) AS missing_id,
       COUNT(*) - COUNT(country) AS missing_country,
       COUNT(*) - COUNT(city) AS missing_city,
       COUNT(*) - COUNT(store_name) AS missing_name
FROM stores;
