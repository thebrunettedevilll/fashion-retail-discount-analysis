CREATE TABLE stores (
    store_id INTEGER PRIMARY KEY,
	country TEXT,
	city TEXT,
	store_name TEXT,
	number_of_employees INTEGER,
	zip_code TEXT,
	latitude NUMERIC(10,4),
	longitude NUMERIC(10,4)
);

SELECT*
FROM stores
LIMIT 10;

SELECT COUNT(*) AS total_stores
FROM stores;

SELECT country,
		COUNT(*) AS total_stores
FROM stores
GROUP BY country
ORDER BY total_stores DESC;

SELECT store_id,
		country,
		city,
		number_of_employees
FROM stores
WHERE country = 'United States';

SELECT COUNT(*) - COUNT(store_id) AS missing_id,
		COUNT(*) - COUNT(country) AS missing_country,
		COUNT(*) - COUNT(city) AS missing_city,
		COUNT(*) - COUNT(store_name) AS missing_name
FROM stores;

SELECT store_id,
       COUNT(*) AS duplicate_count
FROM stores
GROUP BY store_id
HAVING COUNT(*) > 1;