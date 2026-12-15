# SQL Cheat Sheet for QA (PostgreSQL)

🌐 [Читать на русском](sql_cheat_sheet.ru.md)

Practical SQL patterns for verifying application data after UI or API actions: finding duplicates, broken relations, `NULL` values, stuck statuses, and amount mismatches.

## Table of Contents
- [1. Basic Selection and Filtering](#1-basic-selection-and-filtering)
- [2. Checking NULLs and Defaults (COALESCE)](#2-checking-nulls-and-defaults-coalesce)
- [3. Table Joins (JOIN) and Finding Orphaned Records](#3-table-joins-join-and-finding-orphaned-records)
- [4. Aggregation, GROUP BY, and HAVING - Duplicates and Anomalies](#4-aggregation-group-by-and-having--duplicates-and-anomalies)
- [5. Verifying Amount Mismatches and Business Rules](#5-verifying-amount-mismatches-and-business-rules)
- [6. Safe Test Data Updates](#6-safe-test-data-updates)

---
### 1. Basic Selection and Filtering

Inspect recent records by timestamp (`ORDER BY ... DESC LIMIT`) and filter by status sets (`IN`), date ranges (`BETWEEN` or half-open intervals), or case-insensitive patterns (`ILIKE`).

```sql
-- Latest 20 orders with key columns
SELECT id, user_id, status, total_amount, created_at
FROM orders
ORDER BY created_at DESC
LIMIT 20;

-- Orders in active statuses within a specific time window
SELECT id, user_id, status, total_amount, created_at
FROM orders
WHERE status IN ('pending', 'paid')
  AND created_at >= TIMESTAMP '2026-12-01 00:00:00'
  AND created_at <  TIMESTAMP '2026-12-16 00:00:00';

-- Find users by partial email (case-insensitive)
SELECT id, email, created_at
FROM users
WHERE email ILIKE '%@example.com%';
````

### 2. Checking NULLs and Defaults (COALESCE)

In SQL, `= NULL` does not match rows - always use `IS NULL` or `IS NOT NULL`. Use `COALESCE` to handle nullable fields cleanly during checks or calculations.

```sql
-- Users missing a phone number or having a blank name
SELECT id, email, phone
FROM users
WHERE phone IS NULL
   OR TRIM(COALESCE(full_name, '')) = '';

-- Order amount after applying optional discount (where discount_amount may be NULL)
SELECT id,
       total_amount,
       COALESCE(discount_amount, 0) AS discount_clean,
       total_amount - COALESCE(discount_amount, 0) AS payable_amount
FROM orders;
```

### 3. Table Joins (JOIN) and Finding Orphaned Records

Use `INNER JOIN` to combine related records, and `LEFT JOIN ... WHERE right_table.id IS NULL` to detect missing links (such as an order without a user or a `paid` order without a payment).

```sql
-- Orders joined with user details
SELECT o.id AS order_id,
       u.email,
       o.status,
       o.total_amount
FROM orders o
INNER JOIN users u ON u.id = o.user_id;

-- Orders referencing a non-existent user (orphaned / broken foreign reference)
SELECT o.id AS order_id,
       o.user_id,
       o.status
FROM orders o
LEFT JOIN users u ON u.id = o.user_id
WHERE u.id IS NULL;

-- Orders marked 'paid' with no matching succeeded payment
SELECT o.id AS order_id,
       o.total_amount,
       p.id AS payment_id,
       p.status AS payment_status
FROM orders o
LEFT JOIN payments p
  ON p.order_id = o.id
 AND p.status = 'succeeded'
WHERE o.status = 'paid'
  AND p.id IS NULL;
```

### 4. Aggregation, GROUP BY, and HAVING - Duplicates and Anomalies

`WHERE` filters rows before grouping, while `HAVING` filters grouped aggregates (such as counts greater than `1`).

```sql
-- Duplicate email addresses across users
SELECT email,
       COUNT(*) AS duplicates_count
FROM users
GROUP BY email
HAVING COUNT(*) > 1
ORDER BY duplicates_count DESC;

-- Stuck 'pending' orders older than 24 hours
SELECT id,
       user_id,
       status,
       created_at
FROM orders
WHERE status = 'pending'
  AND created_at < NOW() - INTERVAL '24 hours';

-- Users with multiple paid orders and their total spend
SELECT user_id,
       COUNT(*) AS orders_count,
       SUM(total_amount) AS total_spent
FROM orders
WHERE status = 'paid'
GROUP BY user_id
HAVING COUNT(*) >= 2;
```

### 5. Verifying Amount Mismatches and Business Rules

A common defect across frontend, cart, and backend services is an order total that does not match the sum of line items (`order_items`) or payment records.

```sql
-- Compare order total against sum of line items (quantity * unit_price)
SELECT o.id AS order_id,
       o.total_amount AS order_total,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS items_total,
       o.total_amount - COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS diff
FROM orders o
LEFT JOIN order_items oi ON oi.order_id = o.id
GROUP BY o.id, o.total_amount
HAVING o.total_amount <> COALESCE(SUM(oi.quantity * oi.unit_price), 0);

-- Non-positive quantities or negative prices in order items
SELECT id, order_id, product_name, quantity, unit_price
FROM order_items
WHERE quantity <= 0
   OR unit_price < 0;
```

### 6. Safe Test Data Updates

Always preview matching rows with `SELECT` using the exact same `WHERE` clause before running `UPDATE` or `DELETE`, and test mutations inside a transaction.

```sql
-- 1. Preview target rows first
SELECT id, status
FROM orders
WHERE id = 1042;

-- 2. Update inside a transaction and verify before committing
BEGIN;

UPDATE orders
SET status = 'cancelled'
WHERE id = 1042
  AND status = 'pending';

-- Commit if expected, or rollback to keep test data clean
ROLLBACK;
```
