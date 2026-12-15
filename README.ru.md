# Практика SQL для QA (PostgreSQL)

🌐 [Read in English](README.md)

Практическая шпаргалка по SQL и задачи на проверку целостности данных для QA-инженеров: готовые шаблоны запросов для PostgreSQL, конфигурация Docker Compose для быстрого локального запуска и мини-проект по аудиту базы продаж автомобилей с намеренно заложенными аномалиями.

## Структура репозитория

| Путь (RU) | Путь (EN) | Описание |
| :--- | :--- | :--- |
| [`docker-compose.yml`](docker-compose.yml) | [`docker-compose.yml`](docker-compose.yml) | Поднимает PostgreSQL 16 (база `qa_practice`) с автоматической инициализацией скриптов из `data-validation-cars/` |
| [`sql_cheat_sheet.ru.md`](sql_cheat_sheet.ru.md) | [`sql_cheat_sheet.md`](sql_cheat_sheet.md) | Практические SQL-паттерны для QA: фильтрация, `NULL`/`COALESCE`, поиск битых связей через `JOIN`, дублей через `GROUP BY ... HAVING`, расхождений сумм и безопасные `UPDATE` |
| [`data_validation_cars/`](data_validation_cars/) | [`data_validation_cars/`](data_validation_cars/) | Практический кейс (`customers`, `cars`, `orders`, `payments`): схема таблиц (`schema.sql`), тестовые данные с 8 заложенными аномалиями (`seed.sql`), проверочные и аналитические запросы (`validation_queries.sql`) и описание ([`README.ru.md`](data_validation_cars/README.ru.md) / [`README.md`](data_validation_cars/README.md)) |

## Какие QA-задачи отрабатываются
- **Целостность связей («осиротевшие» записи):** поиск заказов без покупателя (`LEFT JOIN ... WHERE id IS NULL`) и заказов в статусе `paid` без успешного платежа.
- **Поиск дублей и пустых значений:** выявление дублирующихся email покупателей (`GROUP BY ... HAVING COUNT(*) > 1`) и незаполненных городов.
- **Сверка расчетов и оплат:** проверка соответствия итоговой суммы заказа базовой цене авто и скидке, а также сверка суммы платежей с суммой заказа.
- **Зависшие статусы, граничные значения и срезы:** поиск заказов, застрявших в `pending`, отрицательных цен авто и аналитика продаж по городам и маркам машин.

## Быстрый старт через Docker и Linux

### 1. Запустить PostgreSQL и проверить статус контейнера
```
docker compose up -d
docker compose ps
```
### 2. Проверить созданные таблицы и количество записей
```
docker compose exec postgres psql -U qa_user -d qa_practice -c "\dt"
docker compose exec postgres psql -U qa_user -d qa_practice -c "
SELECT 'customers' AS tbl, COUNT(*) FROM customers
UNION ALL SELECT 'cars', COUNT(*) FROM cars
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'payments', COUNT(*) FROM payments;"
```
### 3. Выполнить проверочные и аналитические запросы
```
docker compose exec -T postgres psql -U qa_user -d qa_practice < data_validation_cars/validation_queries.sql
```
### 4. Сбросить базу к исходному состоянию (при необходимости)
PostgreSQL выполняет скрипты из /docker-entrypoint-initdb.d только при первом создании пустого тома. Чтобы очистить изменения и заново накатить схему и тестовые данные:

```
docker compose down -v
docker compose up -d
```
Альтернатива: запуск на уже установленном локальном PostgreSQL
```
psql -U postgres -d qa_practice -f data_validation_cars/schema.sql
psql -U postgres -d qa_practice -f data_validation_cars/seed.sql
psql -U postgres -d qa_practice -f data_validation_cars/validation_queries.sql
```
