-- Schema for QA data validation practice: car sales & buyers
-- Intentionally omits strict FOREIGN KEY / CHECK constraints on some columns
-- so seeded test data can contain realistic data anomalies for QA detection.

DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS cars;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
    id SERIAL PRIMARY KEY,
    full_name VARCHAR(120) NOT NULL,
    email VARCHAR(160) NOT NULL,
    city VARCHAR(80) NOT NULL,
    registered_at TIMESTAMP NOT NULL
);

CREATE TABLE cars (
    id SERIAL PRIMARY KEY,
    brand VARCHAR(60) NOT NULL,
    model VARCHAR(80) NOT NULL,
    model_year INTEGER NOT NULL,
    base_price NUMERIC(12, 2) NOT NULL,
    stock_status VARCHAR(30) NOT NULL -- e.g. 'available', 'reserved', 'sold'
);

CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    customer_id INTEGER NOT NULL,
    car_id INTEGER NOT NULL,
    discount_pct NUMERIC(5, 2) DEFAULT 0,
    final_price NUMERIC(12, 2) NOT NULL,
    status VARCHAR(30) NOT NULL, -- e.g. 'pending', 'paid', 'cancelled'
    created_at TIMESTAMP NOT NULL
);

CREATE TABLE payments (
    id SERIAL PRIMARY KEY,
    order_id INTEGER NOT NULL,
    amount NUMERIC(12, 2) NOT NULL,
    payment_method VARCHAR(40) NOT NULL, -- e.g. 'card', 'bank_transfer', 'cash'
    status VARCHAR(30) NOT NULL, -- e.g. 'succeeded', 'failed', 'pending'
    paid_at TIMESTAMP
);
