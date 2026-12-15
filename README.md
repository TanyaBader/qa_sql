# QA SQL Practice (PostgreSQL)

🌐 [Читать на русском](README.ru.md)

Practical SQL reference and data-validation exercises for QA Engineers: ready-to-use PostgreSQL query templates and a hands-on car sales & buyers database audit with intentional data anomalies.

## Repository Structure

| Path (EN) | Path (RU) | Description |
| :--- | :--- | :--- |
| [`sql_cheat_sheet.md`](sql_cheat_sheet.md) | [`sql_cheat_sheet.ru.md`](sql_cheat_sheet.ru.md) | Practical PostgreSQL patterns for QA: filtering, `NULL`/`COALESCE`, `JOIN` orphan checks, `GROUP BY ... HAVING` duplicates, amount reconciliation, and safe test data updates |
| [`data_validation_cars/`](data_validation_cars/) | [`data_validation_cars/`](data_validation_cars/) | Case study (`customers`, `cars`, `orders`, `payments`): schema (`schema.sql`), seeded dataset with 8 intentional defects (`seed.sql`), diagnostic & analytics queries (`validation_queries.sql`), and case overview ([`README.md`](data_validation_cars/README.md) / [`README.ru.md`](data_validation_cars/README.ru.md)) |

## Key QA Scenarios Covered
- **Data Integrity & Orphaned Records:** Detecting orders referencing non-existent customers (`LEFT JOIN ... WHERE id IS NULL`) and `paid` orders lacking a `succeeded` payment.
- **Duplicates & Missing Values:** Identifying duplicate buyer emails (`GROUP BY ... HAVING COUNT(*) > 1`) and blank city fields.
- **Pricing & Payment Reconciliation:** Verifying order `final_price` against vehicle `base_price` and `discount_pct`, and matching paid amounts against order totals.
- **Stuck States & Boundary Values:** Finding stale `pending` orders and non-positive car prices, plus revenue/order breakdowns by customer city and car brand.

## How to Run Locally
You can execute the SQL scripts in any PostgreSQL 14+ environment (local `psql`, Docker container, or online sandbox such as DB Fiddle):

```bash
psql -U postgres -d qa_practice -f data-validation-cars/schema.sql
psql -U postgres -d qa_practice -f data-validation-cars/seed.sql
psql -U postgres -d qa_practice -f data-validation-cars/validation_queries.sql
