SET search_path TO public;

-- Run once in a fresh database. Load one CSV per table before analysis.
BEGIN;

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

CREATE TABLE discounts (
    start_date DATE,
    end_date DATE,
    discount NUMERIC(3,2),
    description TEXT,
    category TEXT,
    sub_category TEXT
);

CREATE TABLE transactions_source (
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

COMMIT;
