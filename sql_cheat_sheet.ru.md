# SQL-шпаргалка для QA (PostgreSQL)

🌐 [Read in English](sql_cheat_sheet.md)

Практические SQL-паттерны для проверки данных после действий в UI или через API: поиск дублей, битых связей, `NULL`-значений, зависших статусов и расхождений сумм.

## Содержание
- [1. Базовая выборка и фильтрация](#1-базовая-выборка-и-фильтрация)
- [2. Проверка NULL и значения по умолчанию (COALESCE)](#2-проверка-null-и-значение-по-умолчанию-coalesce)
- [3. Соединения таблиц (JOIN) и поиск «осиротевших» записей](#3-соединения-таблиц-join-и-поиск-осиротевших-записей)
- [4. Агрегация, GROUP BY и HAVING - поиск дублей и аномалий](#4-агрегация-group-by-и-having--поиск-дублей-и-аномалий)
- [5. Проверка расхождений сумм и бизнес-правил](#5-проверка-расхождений-сумм-и-бизнес-правил)
- [6. Безопасная правка тестовых данных](#6-безопасная-правка-тестовых-данных)

---
### 1. Базовая выборка и фильтрация

Проверяйте свежие записи по времени (`ORDER BY ... DESC LIMIT`) и фильтруйте по списку статусов (`IN`), диапазону дат (`BETWEEN`) или шаблону строки (`ILIKE`).
```sql
-- Последние 20 заказов с нужными колонками
SELECT id, user_id, status, total_amount, created_at
FROM orders
ORDER BY created_at DESC
LIMIT 20;

-- Поиск заказов в активных статусах за период
SELECT id, user_id, status, total_amount, created_at
FROM orders
WHERE status IN ('pending', 'paid')
  AND created_at >= TIMESTAMP '2026-12-01 00:00:00'
  AND created_at <  TIMESTAMP '2026-12-16 00:00:00';

-- Поиск пользователя по части email без учёта регистра
SELECT id, email, created_at
FROM users
WHERE email ILIKE '%@example.com%';
```
### 2. Проверка NULL и значения по умолчанию (COALESCE)

В SQL сравнение `= NULL` не работает - всегда используйте `IS NULL` или `IS NOT NULL`. `COALESCE` помогает подставить значение по умолчанию при проверке вычислений или отчётов.
```sql
-- Пользователи без подтверждённого телефона или с пустым именем
SELECT id, email, phone
FROM users
WHERE phone IS NULL
   OR TRIM(COALESCE(full_name, '')) = '';

-- Сумма с учётом скидки, где discount_amount может быть NULL
SELECT id,
       total_amount,
       COALESCE(discount_amount, 0) AS discount_clean,
       total_amount - COALESCE(discount_amount, 0) AS payable_amount
FROM orders;
```
### 3. Соединения таблиц (JOIN) и поиск «осиротевших» записей

`INNER JOIN` показывает связанные данные, а `LEFT JOIN ... WHERE right_table.id IS NULL` находит записи, у которых потерялась связь (например, заказ без пользователя или оплаченный заказ без записи в платежах).

```sql
-- Заказы с данными пользователя
SELECT o.id AS order_id,
       u.email,
       o.status,
       o.total_amount
FROM orders o
INNER JOIN users u ON u.id = o.user_id;

-- Заказы со ссылкой на несуществующего пользователя (битый внешний ключ / аномалия данных)
SELECT o.id AS order_id,
       o.user_id,
       o.status
FROM orders o
LEFT JOIN users u ON u.id = o.user_id
WHERE u.id IS NULL;

-- Заказы в статусе 'paid', по которым нет успешного платежа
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

### 4. Агрегация, GROUP BY и HAVING - поиск дублей и аномалий

`WHERE` фильтрует строки до группировки, а `HAVING` - уже сгруппированные данные (например, количество повторов больше 1).

```sql
-- Поиск дублей email среди пользователей
SELECT email,
       COUNT(*) AS duplicates_count
FROM users
GROUP BY email
HAVING COUNT(*) > 1
ORDER BY duplicates_count DESC;

-- Поиск зависших заказов в статусе 'pending' старше 24 часов
SELECT id,
       user_id,
       status,
       created_at
FROM orders
WHERE status = 'pending'
  AND created_at < NOW() - INTERVAL '24 hours';

-- Пользователи с несколькими заказами и их суммарный оборот
SELECT user_id,
       COUNT(*) AS orders_count,
       SUM(total_amount) AS total_spent
FROM orders
WHERE status = 'paid'
GROUP BY user_id
HAVING COUNT(*) >= 2;
```

### 5. Проверка расхождений сумм и бизнес-правил

Частый баг на стыке фронта, корзины и бэкенда - когда сумма заказа в `orders` не совпадает с суммой позиций (`order_items`) или с оплаченной суммой (`payments`).

```sql
-- Сравнение суммы заказа из таблицы orders с суммой позиций (quantity * unit_price)
SELECT o.id AS order_id,
       o.total_amount AS order_total,
       COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS items_total,
       o.total_amount - COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS diff
FROM orders o
LEFT JOIN order_items oi ON oi.order_id = o.id
GROUP BY o.id, o.total_amount
HAVING o.total_amount <> COALESCE(SUM(oi.quantity * oi.unit_price), 0);

-- Отрицательные или нулевые значения количества и цены в позициях заказа
SELECT id, order_id, product_name, quantity, unit_price
FROM order_items
WHERE quantity <= 0
   OR unit_price < 0;
```

### 6. Безопасная правка тестовых данных

Перед `UPDATE` или `DELETE` всегда проверяйте выборку через `SELECT` с тем же `WHERE` и по возможности оборачивайте изменение в транзакцию.

```sql
-- 1. Сначала смотрим, какие строки попадут под условие
SELECT id, status
FROM orders
WHERE id = 1042;

-- 2. Меняем статус в транзакции и проверяем результат
BEGIN;

UPDATE orders
SET status = 'cancelled'
WHERE id = 1042
  AND status = 'pending';

-- После проверки: COMMIT; (или ROLLBACK;, если что-то пошло не так)
ROLLBACK;
```
