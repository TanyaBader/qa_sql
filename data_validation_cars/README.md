# Data Validation Case Study - Car Sales & Buyers (`data_validation_cars`)

🌐 [Читать на русском](README.ru.md)

A practical PostgreSQL exercise focused on finding data integrity defects, pricing mismatches, payment discrepancies, and status anomalies across buyers, cities, car brands, orders, and payments.

## Files in This Folder

| File | Purpose |
| :--- | :--- |
| [`schema.sql`](schema.sql) | Creates `customers`, `cars`, `orders`, and `payments` tables (intentionally omitting strict foreign keys or check constraints on select columns so test anomalies can be loaded) |
| [`seed.sql`](seed.sql) | Populates baseline records plus **8 intentional data anomalies** |
| [`validation_queries.sql`](validation_queries.sql) | Diagnostic SQL queries to detect all 8 anomalies and inspect breakdowns by customer city and car brand |

## Database Schema Overview

- **`customers`** - buyer profiles (`id`, `full_name`, `email`, `city`, `registered_at`).
- **`cars`** - catalog vehicles (`id`, `brand`, `model`, `model_year`, `base_price`, `stock_status`).
- **`orders`** - car purchase orders (`id`, `customer_id`, `car_id`, `discount_pct`, `final_price`, `status`, `created_at`).
- **`payments`** - payment attempts and settlements (`id`, `order_id`, `amount`, `payment_method`, `status`, `paid_at`).

## Seeded Data Anomalies (8 Defects)

1. **Duplicate customer email (`customers.email`)** - two customer rows share `anna.smirnova@example.com` (`id = 1` and `id = 6`).
2. **Blank customer city (`customers.city`)** - customer `id = 7` (`Sergey Lebedev`) has an empty string `''` for city.
3. **Negative car base price (`cars.base_price`)** - car `id = 6` (`Chery Tiggo 7 Pro`) has a negative base price (`-150000.00`).
4. **Order discount / `final_price` mismatch (`orders.final_price`)** - order `id = 104` has `base_price = 8900000.00` and `discount_pct = 5.00` (expected `8455000.00`), yet `final_price` is stored as `8900000.00`.
5. **Orphaned order (`orders.customer_id`)** - order `id = 105` references non-existent `customer_id = 999`.
6. **Order marked `paid` without a `succeeded` payment** - order `id = 106` has `status = 'paid'`, while its payment `id = 504` has `status = 'failed'`.
7. **Payment amount less than order `final_price`** - order `id = 104` (`final_price = 8900000.00`) only has a `succeeded` payment `id = 503` for `8000000.00`.
8. **Stale `pending` order (`orders.status` & `created_at`)** - order `id = 107` remains in `pending` status since `2026-11-02`.

## Validation & Analytics Scenarios

In [`validation_queries.sql`](validation_queries.sql), queries are grouped into two parts:
- **Part 1 - Anomaly & Integrity Checks (Queries 1–8):** locates duplicate emails, blank cities, non-positive vehicle prices, incorrect discount math, missing customer links, unpaid/failed-payment `paid` orders, underpayments, and stale `pending` orders.
- **Part 2 - Breakdowns by City & Car Brand (Queries 9–10):** aggregates total orders, `paid` and `cancelled` order counts, and `paid` revenue grouped by customer city and car brand.

## How to Run

```bash
psql -U postgres -d qa_practice -f schema.sql
psql -U postgres -d qa_practice -f seed.sql
psql -U postgres -d qa_practice -f validation_queries.sql
