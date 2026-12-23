CREATE TABLE transactions (
    invoice_id TEXT,
    line INTEGER,
    customer_id INTEGER,
    product_id INTEGER,
    size TEXT,
    color TEXT,
    unit_price NUMERIC,
    quantity INTEGER,
    transaction_date TIMESTAMP,
    discount NUMERIC,
    line_total NUMERIC,
    store_id INTEGER,
    employee_id INTEGER,
    currency TEXT,
    currency_symbol TEXT,
    sku TEXT,
    transaction_type TEXT,
    payment_method TEXT,
    invoice_total NUMERIC
);

SELECT *
FROM transactions
LIMIT 10;

SELECT COUNT(*) AS total_records,
       COUNT(DISTINCT invoice_id) AS total_invoices
FROM transactions;

SELECT MIN(transaction_date) AS earliest_transaction,
       MAX(transaction_date) AS latest_transaction
FROM transactions;

SELECT transaction_type,
       COUNT(*) AS total_records
FROM transactions
GROUP BY transaction_type;

SELECT currency,
       COUNT(*) AS total_records
FROM transactions
GROUP BY currency
ORDER BY total_records DESC;

SELECT COUNT(*) AS total_records,
       COUNT(DISTINCT invoice_id) AS total_invoices,
       COUNT(DISTINCT customer_id) AS total_customers,
       COUNT(DISTINCT product_id) AS total_products,
       COUNT(DISTINCT store_id) AS total_stores,
       MIN(transaction_date) AS earliest_transaction,
       MAX(transaction_date) AS latest_transaction
FROM transactions;

SELECT COUNT(*) - COUNT(invoice_id) AS missing_invoice,
       COUNT(*) - COUNT(line) AS missing_line,
       COUNT(*) - COUNT(customer_id) AS missing_customer,
       COUNT(*) - COUNT(product_id) AS missing_product,
       COUNT(*) - COUNT(size) AS missing_size,
       COUNT(*) - COUNT(color) AS missing_color,
       COUNT(*) - COUNT(unit_price) AS missing_price,
       COUNT(*) - COUNT(quantity) AS missing_quantity,
       COUNT(*) - COUNT(transaction_date) AS missing_date,
       COUNT(*) - COUNT(discount) AS missing_discount,
       COUNT(*) - COUNT(line_total) AS missing_line_total,
       COUNT(*) - COUNT(store_id) AS missing_store,
       COUNT(*) - COUNT(employee_id) AS missing_employee,
       COUNT(*) - COUNT(currency) AS missing_currency,
       COUNT(*) - COUNT(currency_symbol) AS missing_symbol,
       COUNT(*) - COUNT(sku) AS missing_sku,
       COUNT(*) - COUNT(transaction_type) AS missing_type,
       COUNT(*) - COUNT(payment_method) AS missing_payment,
       COUNT(*) - COUNT(invoice_total) AS missing_invoice_total
FROM transactions;

SELECT invoice_id,
       line,
       COUNT(*) AS duplicate_count
FROM transactions
GROUP BY invoice_id, line
HAVING COUNT(*) > 1
LIMIT 20;

SELECT transaction_type,
       COUNT(*) AS total_records,
       MIN(quantity) AS min_quantity,
       MAX(quantity) AS max_quantity,
       MIN(line_total) AS min_amount,
       MAX(line_total) AS max_amount
FROM transactions
GROUP BY transaction_type;

SELECT currency,
       COUNT(*) AS total_records
FROM transactions
GROUP BY currency
ORDER BY total_records DESC;

SELECT transaction_type,
       COUNT(*) AS inconsistent_records
FROM transactions
WHERE ABS(
    line_total -
    (unit_price * quantity * (1 - discount))
) > 0.01
GROUP BY transaction_type;

SELECT s.country,
       t.currency,
       COUNT(*) AS total_records,
       COUNT(DISTINCT t.invoice_id) AS total_invoices,
       COUNT(DISTINCT t.store_id) AS total_stores
FROM transactions t
INNER JOIN stores s
    ON t.store_id = s.store_id
WHERE s.country = 'United States'
GROUP BY s.country, t.currency;

SELECT invoice_id,
       line,
       COUNT(*) AS duplicate_count
FROM transactions
GROUP BY invoice_id, line
HAVING COUNT(*) > 1
LIMIT 20;

CREATE TABLE transactions_clean AS
SELECT DISTINCT *
FROM transactions;

SELECT COUNT(*) AS total_records,
       COUNT(DISTINCT invoice_id) AS total_invoices,
       COUNT(DISTINCT customer_id) AS total_customers,
       COUNT(DISTINCT product_id) AS total_products,
       COUNT(DISTINCT store_id) AS total_stores
FROM transactions_clean;

SELECT invoice_id,
       line,
       COUNT(*) AS record_count
FROM transactions_clean
GROUP BY invoice_id, line
HAVING COUNT(*) > 1
    OR invoice_id IS NULL
    OR line IS NULL;

SELECT *
FROM transactions_clean
WHERE invoice_id = 'RET-US-002-01985100'
  AND line = 1;

 SELECT invoice_id,
       line,
       transaction_date,
       COUNT(*) AS record_count
FROM transactions_clean
GROUP BY invoice_id, line, transaction_date
HAVING COUNT(*) > 1
    OR invoice_id IS NULL

WITH repeated_records AS (
    SELECT invoice_id,
           line,
           transaction_date,
           COUNT(*) AS occurrences
    FROM transactions_clean
    GROUP BY invoice_id, line, transaction_date
    HAVING COUNT(*) > 1
)
SELECT LEFT(invoice_id, 3) AS transaction_prefix,
       COUNT(*) AS repeated_groups,
       SUM(occurrences) AS affected_records,
       SUM(occurrences - 1) AS additional_records
FROM repeated_records
GROUP BY LEFT(invoice_id, 3);
    OR line IS NULL
    OR transaction_date IS NULL;

SELECT product_id,
       quantity,
       unit_price,
       discount,
       line_total,
       invoice_total,
       employee_id,
       payment_method
FROM transactions_clean
WHERE invoice_id = 'RET-US-001-03627484'
  AND line = 2;

 SELECT invoice_id,
       line,
       transaction_date,
       product_id,
       COUNT(*) AS record_count
FROM transactions_clean
GROUP BY invoice_id,
         line,
         transaction_date,
         product_id
HAVING COUNT(*) > 1;

SELECT transaction_type,
       COUNT(*) AS total_records,
       MIN(quantity) AS min_quantity,
       MAX(quantity) AS max_quantity,
       MIN(line_total) AS min_amount,
       MAX(line_total) AS max_amount,
       COUNT(*) FILTER (WHERE line_total < 0)
           AS negative_amounts,
       COUNT(*) FILTER (WHERE line_total > 0)
           AS positive_amounts
FROM transactions_clean
GROUP BY transaction_type;

WITH return_duplicates AS (
    SELECT t,
           COUNT(*) AS occurrences
    FROM transactions t
    WHERE transaction_type = 'Return'
    GROUP BY t
)
SELECT occurrences,
       COUNT(*) AS unique_groups,
       SUM(occurrences) AS total_records
FROM return_duplicates
GROUP BY occurrences
ORDER BY occurrences;

CREATE TABLE transactions_source
(LIKE transactions);

SELECT transaction_type,
       COUNT(*) AS total_records
FROM transactions_source
GROUP BY transaction_type;

SELECT transaction_type,
       COUNT(*) AS inconsistent_records
FROM transactions_source
WHERE ABS(
    line_total -
    CASE
        WHEN transaction_type = 'Sale'
        THEN unit_price * quantity * (1 - discount)
        WHEN transaction_type = 'Return'
        THEN -unit_price * quantity * (1 - discount)
    END
) > 0.01
GROUP BY transaction_type;

SELECT invoice_id,
       unit_price,
       quantity,
       discount,
       line_total,
       ROUND(
           -unit_price * quantity * (1 - discount),
           2
       ) AS expected_total,
       ROUND(
           line_total + unit_price * quantity * (1 - discount),
           2
       ) AS difference
FROM transactions_source
WHERE transaction_type = 'Return'
  AND ABS(
      line_total + unit_price * quantity * (1 - discount)
  ) > 0.01
LIMIT 20;

SELECT discount AS recorded_discount,
       ROUND(
           (1 - ABS(line_total) /
           NULLIF(unit_price * quantity, 0)) * 100,
           2
       ) AS implied_discount_percent,
       COUNT(*) AS total_records
FROM transactions_source
WHERE transaction_type = 'Return'
  AND ABS(
      line_total + unit_price * quantity * (1 - discount)
  ) > 0.01
GROUP BY recorded_discount, implied_discount_percent
ORDER BY total_records DESC;

SELECT s.country,
       t.currency,
       t.transaction_type,
       COUNT(*) AS total_records,
       COUNT(DISTINCT t.customer_id) AS total_customers,
       COUNT(DISTINCT t.store_id) AS total_stores,
       ROUND(SUM(t.line_total), 2) AS total_amount
FROM transactions_source t
INNER JOIN stores s
    ON t.store_id = s.store_id
WHERE s.country = 'United States'
GROUP BY s.country,
         t.currency,
         t.transaction_type;

SELECT
    COUNT(*) - COUNT(t.invoice_id) AS missing_invoice,
    COUNT(*) - COUNT(t.line) AS missing_line,
    COUNT(*) - COUNT(t.customer_id) AS missing_customer,
    COUNT(*) - COUNT(t.product_id) AS missing_product,
    COUNT(*) - COUNT(t.quantity) AS missing_quantity,
    COUNT(*) - COUNT(t.unit_price) AS missing_price,
    COUNT(*) - COUNT(t.discount) AS missing_discount,
    COUNT(*) - COUNT(t.line_total) AS missing_total,
    COUNT(*) - COUNT(t.transaction_date) AS missing_date,
    COUNT(*) - COUNT(t.transaction_type) AS missing_type
FROM transactions_source t
INNER JOIN stores s
    ON t.store_id = s.store_id
WHERE s.country = 'United States';

WITH original AS (
    SELECT COUNT(*) AS original_records,
           SUM(t.line_total) AS original_returns
    FROM transactions_source t
    JOIN stores s ON t.store_id = s.store_id
    WHERE s.country = 'United States'
      AND t.transaction_type = 'Return'
),
cleaned AS (
    SELECT COUNT(*) AS cleaned_records,
           SUM(t.line_total) AS cleaned_returns
    FROM transactions_clean t
    JOIN stores s ON t.store_id = s.store_id
    WHERE s.country = 'United States'
      AND t.transaction_type = 'Return'
)
SELECT original_records,
       cleaned_records,
       original_records - cleaned_records
           AS additional_records,
       ROUND(ABS(original_returns - cleaned_returns), 2)
           AS financial_difference
FROM original
CROSS JOIN cleaned;