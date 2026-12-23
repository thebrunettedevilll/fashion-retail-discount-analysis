SET search_path TO public;

-- Audit the single source import. Repeated return lines can be legitimate.
-- Never use SELECT DISTINCT to rebuild the transaction ledger.
SELECT COUNT(*) AS total_records,
       COUNT(DISTINCT invoice_id) AS total_invoices,
       COUNT(DISTINCT customer_id) AS total_customers,
       COUNT(DISTINCT product_id) AS total_products,
       COUNT(DISTINCT store_id) AS total_stores,
       MIN(transaction_date) AS earliest_transaction,
       MAX(transaction_date) AS latest_transaction
FROM transactions_source;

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
FROM transactions_source;

-- Identify repeated keys independently for sales and returns.
WITH repeated AS (
    SELECT transaction_type, invoice_id, line, transaction_date, COUNT(*) AS n
    FROM transactions_source
    GROUP BY transaction_type, invoice_id, line, transaction_date
    HAVING COUNT(*) > 1
)
SELECT transaction_type, COUNT(*) AS repeated_keys, SUM(n - 1) AS additional_rows
FROM repeated
GROUP BY transaction_type;

SELECT t.currency, t.transaction_type, COUNT(*) AS records,
       COUNT(*) FILTER (WHERE t.quantity <= 0 OR t.discount NOT BETWEEN 0 AND 1
                        OR t.transaction_type NOT IN ('Sale', 'Return')
                        OR (t.transaction_type = 'Sale' AND t.line_total < 0)
                        OR (t.transaction_type = 'Return' AND t.line_total > 0)) AS suspect_rows,
       COUNT(*) FILTER (WHERE s.store_id IS NULL) AS missing_store
FROM transactions_source t
LEFT JOIN stores s ON s.store_id = t.store_id
GROUP BY t.currency, t.transaction_type
ORDER BY t.currency, t.transaction_type;

-- Compare expected and booked amounts with a one-cent tolerance.
-- Keep signed line_total even when the recorded discount differs from the implied refund.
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

SELECT discount * 100 AS recorded_discount_pct,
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
GROUP BY recorded_discount_pct, implied_discount_percent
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

-- Quantify the US refund amount that exact-row deduplication would remove.
WITH identical AS (
    SELECT t AS row_data, COUNT(*) AS copies
    FROM transactions_source t
    JOIN stores s ON s.store_id = t.store_id
    WHERE s.country = 'United States' AND t.transaction_type = 'Return'
    GROUP BY t
)
SELECT SUM(copies - 1) AS additional_rows,
       ABS(SUM((copies - 1) * (row_data).line_total)) AS refund_difference
FROM identical;
