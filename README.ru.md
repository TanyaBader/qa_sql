# Практика SQL для QA (PostgreSQL)

🌐 [Read in English](README.md)

Практическая шпаргалка по SQL и задачи на проверку целостности данных для QA-инженеров: готовые шаблоны запросов для PostgreSQL и мини-проект по аудиту базы продаж автомобилей с намеренно заложенными аномалиями.

## Структура репозитория

| Путь (RU) | Путь (EN) | Описание |
| :--- | :--- | :--- |
| [`sql_cheat_sheet.ru.md`](sql_cheat_sheet.ru.md) | [`sql_cheat_sheet.md`](sql_cheat_sheet.md) | Практические SQL-паттерны для QA: фильтрация, `NULL`/`COALESCE`, поиск битых связей через `JOIN`, дублей через `GROUP BY ... HAVING`, расхождений сумм и безопасные `UPDATE` |
| [`data_validation_cars/`](data_validation_cars/) | [`data_validation_cars/`](data_validation_cars/) | Практический кейс (`customers`, `cars`, `orders`, `payments`): схема таблиц (`schema.sql`), тестовые данные с 8 заложенными аномалиями (`seed.sql`), проверочные и аналитические запросы (`validation_queries.sql`) и описание ([`README.ru.md`](data_validation_cars/README.ru.md) / [`README.md`](data_validation_cars/README.md)) |

## Какие QA-задачи отрабатываются
- **Целостность связей («осиротевшие» записи):** поиск заказов без покупателя (`LEFT JOIN ... WHERE id IS NULL`) и заказов в статусе `paid` без успешного платежа.
- **Поиск дублей и пустых значений:** выявление дублирующихся email покупателей (`GROUP BY ... HAVING COUNT(*) > 1`) и незаполненных городов.
- **Сверка расчётов и оплат:** проверка соответствия итоговой суммы заказа базовой цене авто и скидке, а также сверка суммы платежей с суммой заказа.
- **Зависшие статусы, граничные значения и срезы:** поиск заказов, застрявших в `pending`, отрицательных цен авто и аналитика продаж по городам и маркам машин.

## Как запустить локально
Скрипты можно выполнить в любой среде с PostgreSQL 14+ (локальный `psql`, Docker-контейнер или онлайн-песочница вроде DB Fiddle):

```bash
psql -U postgres -d qa_practice -f data-validation-cars/schema.sql
psql -U postgres -d qa_practice -f data-validation-cars/seed.sql
psql -U postgres -d qa_practice -f data-validation-cars/validation_queries.sql
