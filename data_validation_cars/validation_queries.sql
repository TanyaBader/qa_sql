-- Diagnostic & QA validation queries for data-validation-cars (PostgreSQL)
-- Run after schema.sql and seed.sql to detect seeded data anomalies and inspect breakdowns.

-- ==========================================
-- PART 1: DATA ANOMALY & INTEGRITY CHECKS
-- ==========================================

-- 1. Duplicate customer emails
SELECT email,
       COUNT(*) AS records_count,
       STRING_AGG(id::TEXT, ', ' ORDER BY id) AS customer_ids
FROM customers
GROUP BY email
HAVING COUNT(*) > 1;

-- 2. Missing or blank customer city
SELECT id,
       full_name,
       email,
       city
FROM customers
WHERE city IS NULL
   OR BTRIM(city) = '';

-- 3. Non-positive or negative car base price
SELECT id,
       brand,
       model,
       model_year,
       base_price,
       stock_status
FROM cars
WHERE base_price <= 0;

-- 4. Order final_price mismatch against base_price and discount_pct
SELECT o.id AS order_id,
       o.car_id,
       c.brand,
       c.model,
       c.base_price,
       o.discount_pct,
       o.final_price AS actual_final_price,
       ROUND(c.base_price * (1 - COALESCE(o.discount_pct, 0) / 100.0), 2) AS expected_final_price,
       o.final_price - ROUND(c.base_price * (1 - COALESCE(o.discount_pct, 0) / 100.0), 2) AS price_diff
FROM orders o
JOIN cars c ON c.id = o.car_id
WHERE o.final_price <> ROUND(c.base_price * (1 - COALESCE(o.discount_pct, 0) / 100.0), 2);

-- 5. Orphaned orders referencing a non-existent customer_id
SELECT o.id AS order_id,
       o.customer_id,
       o.car_id,
       o.status,
       o.created_at
FROM orders o
LEFT JOIN customers cu ON cu.id = o.customer_id
WHERE cu.id IS NULL;

-- 6. Orders marked 'paid' with no 'succeeded' payment (e.g., failed or missing payment)
SELECT o.id AS order_id,
       o.customer_id,
       o.final_price,
       o.status AS order_status,
       p.id AS payment_id,
       p.status AS payment_status
FROM orders o
LEFT JOIN payments p
  ON p.order_id = o.id
 AND p.status = 'succeeded'
WHERE o.status = 'paid'
  AND p.id IS NULL;

-- 7. Mismatch between order final_price and total succeeded payments
SELECT o.id AS order_id,
       o.status AS order_status,
       o.final_price AS order_final_price,
       COALESCE(SUM(p.amount) FILTER (WHERE p.status = 'succeeded'), 0) AS paid_amount,
       o.final_price - COALESCE(SUM(p.amount) FILTER (WHERE p.status = 'succeeded'), 0) AS unpaid_diff
FROM orders o
LEFT JOIN payments p ON p.order_id = o.id
GROUP BY o.id, o.status, o.final_price
HAVING o.status = 'paid'
   AND o.final_price <> COALESCE(SUM(p.amount) FILTER (WHERE p.status = 'succeeded'), 0);

-- 8. Stale 'pending' orders older than 7 days (relative to dataset reference date)
SELECT id AS order_id,
       customer_id,
       car_id,
       final_price,
       status,
       created_at
FROM orders
WHERE status = 'pending'
  AND created_at < TIMESTAMP '2026-12-15 00:00:00' - INTERVAL '7 days';


-- ==========================================
-- PART 2: BREAKDOWN BY CITIES & CAR BRANDS
-- ==========================================

-- 9. Orders and revenue by customer city (excluding blank cities)
SELECT NULLIF(BTRIM(cu.city), '') AS city,
       COUNT(o.id) AS total_orders,
       COUNT(o.id) FILTER (WHERE o.status = 'paid') AS paid_orders,
       COALESCE(SUM(o.final_price) FILTER (WHERE o.status = 'paid'), 0) AS paid_revenue
FROM customers cu
LEFT JOIN orders o ON o.customer_id = cu.id
GROUP BY NULLIF(BTRIM(cu.city), '')
ORDER BY paid_revenue DESC NULLS LAST, total_orders DESC;

-- 10. Breakdown by car brand: order counts, statuses, and revenue
SELECT c.brand,
       COUNT(o.id) AS total_orders,
       COUNT(o.id) FILTER (WHERE o.status = 'paid') AS paid_orders,
       COUNT(o.id) FILTER (WHERE o.status = 'cancelled') AS cancelled_orders,
       COALESCE(SUM(o.final_price) FILTER (WHERE o.status = 'paid'), 0) AS paid_revenue
FROM cars c
LEFT JOIN orders o ON o.car_id = c.id
GROUP BY c.brand
ORDER BY paid_revenue DESC, total_orders DESC;
