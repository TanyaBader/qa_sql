# QA SQL Practice (PostgreSQL)

🌐 [Читать на русском](README.ru.md)

Practical SQL reference and data-validation exercises for QA Engineers: ready-to-use PostgreSQL query templates, a Docker Compose setup for local practice, and a hands-on car sales & buyers database audit with intentional data anomalies.

## Repository Structure

| Path (EN) | Path (RU) | Description |
| :--- | :--- | :--- |
| [`docker-compose.yml`](docker-compose.yml) | [`docker-compose.yml`](docker-compose.yml) | Spins up PostgreSQL 16 (`qa_practice` database) with automatic initialization from `data-validation-cars/` |
| [`sql_cheat_sheet.md`](sql_cheat_sheet.md) | [`sql_cheat_sheet.ru.md`](sql_cheat_sheet.ru.md) | Practical PostgreSQL patterns for QA: filtering, `NULL`/`COALESCE`, `JOIN` orphan checks, `GROUP BY ... HAVING` duplicates, amount reconciliation, and safe test data updates |
| [`data_validation_cars/`](data_validation_cars/) | [`data_validation_cars/`](data_validation_cars/) | Case study (`customers`, `cars`, `orders`, `payments`): schema (`schema.sql`), seeded dataset with 8 intentional defects (`seed.sql`), diagnostic & analytics queries (`validation_queries.sql`), and case overview ([`README.md`](data_validation_cars/README.md) / [`README.ru.md`](data_validation_cars/README.ru.md)) |

## Key QA Scenarios Covered
- **Data Integrity & Orphaned Records:** Detecting orders referencing non-existent customers (`LEFT JOIN ... WHERE id IS NULL`) and `paid` orders lacking a `succeeded` payment.
- **Duplicates & Missing Values:** Identifying duplicate buyer emails (`GROUP BY ... HAVING COUNT(*) > 1`) and blank city fields.
- **Pricing & Payment Reconciliation:** Verifying order `final_price` against vehicle `base_price` and `discount_pct`, and matching paid amounts against order totals.
- **Stuck States & Boundary Values:** Finding stale `pending` orders and non-positive car prices, plus revenue/order breakdowns by customer city and car brand.

## Quickstart with Docker & Linux

### 1. Start PostgreSQL and verify container health
```
docker compose up -d
docker compose ps
```
### 2. Verify tables and row counts
```
docker compose exec postgres psql -U qa_user -d qa_practice -c "\dt"
docker compose exec postgres psql -U qa_user -d qa_practice -c "
SELECT 'customers' AS tbl, COUNT(*) FROM customers
UNION ALL SELECT 'cars', COUNT(*) FROM cars
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'payments', COUNT(*) FROM payments;
```
### 3. Run validation and analytics queries
```
docker compose exec -T postgres psql -U qa_user -d qa_practice < data_validation_cars/validation_queries.sql
```
### 4. Reset database to initial seeded state (if needed)
PostgreSQL runs /docker-entrypoint-initdb.d scripts only when creating a fresh volume. To reset all tables and re-seed from scratch:

```
docker compose down -v
docker compose up -d
```
Alternative: Run against an existing local PostgreSQL instance
```
psql -U postgres -d qa_practice -f data_validation_cars/schema.sql
psql -U postgres -d qa_practice -f data_validation_cars/seed.sql
psql -U postgres -d qa_practice -f data_validation_cars/validation_queries.sql
```
