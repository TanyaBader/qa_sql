-- Seed dataset with valid baseline records and intentional data anomalies for QA checks.

INSERT INTO customers (id, full_name, email, city, registered_at) VALUES
(1, 'Anna Smirnova', 'anna.smirnova@example.com', 'Moscow', '2026-10-05 10:15:00'),
(2, 'Dmitry Volkov', 'd.volkov@example.com', 'Saint Petersburg', '2026-10-12 14:20:00'),
(3, 'Elena Morozova', 'elena.morozova@example.com', 'Kazan', '2026-10-18 09:05:00'),
(4, 'Ivan Petrov', 'ivan.petrov@example.com', 'Novosibirsk', '2026-11-01 16:40:00'),
(5, 'Olga Sokolova', 'olga.sokolova@example.com', 'Yekaterinburg', '2026-11-10 11:30:00'),
-- Anomaly 1: duplicate email across two customer records
(6, 'Anna Smirnova', 'anna.smirnova@example.com', 'Moscow', '2026-11-20 13:10:00'),
-- Anomaly 2: missing / blank city value
(7, 'Sergey Lebedev', 's.lebedev@example.com', '', '2026-11-25 18:00:00');

SELECT setval(pg_get_serial_sequence('customers', 'id'), COALESCE((SELECT MAX(id) FROM customers), 1));

INSERT INTO cars (id, brand, model, model_year, base_price, stock_status) VALUES
(1, 'Toyota', 'Camry', 2024, 2850000.00, 'available'),
(2, 'Hyundai', 'Tucson', 2024, 3100000.00, 'available'),
(3, 'Kia', 'K5', 2023, 2550000.00, 'reserved'),
(4, 'BMW', 'X5', 2024, 8900000.00, 'available'),
(5, 'Volkswagen', 'Tiguan', 2023, 3400000.00, 'sold'),
-- Anomaly 3: negative / zero base price on a car
(6, 'Chery', 'Tiggo 7 Pro', 2024, -150000.00, 'available');

SELECT setval(pg_get_serial_sequence('cars', 'id'), COALESCE((SELECT MAX(id) FROM cars), 1));

INSERT INTO orders (id, customer_id, car_id, discount_pct, final_price, status, created_at) VALUES
-- Valid paid order: 2,850,000 with 10% discount -> 2,565,000.00
(101, 1, 1, 10.00, 2565000.00, 'paid', '2026-12-01 12:00:00'),
-- Valid paid order: 3,100,000 with 0% discount -> 3,100,000.00
(102, 2, 2, 0.00, 3100000.00, 'paid', '2026-12-03 15:30:00'),
-- Valid cancelled order
(103, 3, 3, 5.00, 2422500.00, 'cancelled', '2026-12-05 11:20:00'),
-- Anomaly 4: final_price does not match base_price * (1 - discount_pct/100)
-- Expected for car 4 (8,900,000) with 5% discount is 8,455,000.00, not 8,900,000.00
(104, 4, 4, 5.00, 8900000.00, 'paid', '2026-12-08 17:10:00'),
-- Anomaly 5: orphaned order referencing non-existent customer_id = 999
(105, 999, 1, 0.00, 2850000.00, 'pending', '2026-12-10 09:45:00'),
-- Anomaly 6: order marked 'paid', but no succeeded payment exists
(106, 5, 5, 0.00, 3400000.00, 'paid', '2026-12-11 14:00:00'),
-- Anomaly 7: stale 'pending' order created well in the past
(107, 2, 1, 0.00, 2850000.00, 'pending', '2026-11-02 08:30:00');

SELECT setval(pg_get_serial_sequence('orders', 'id'), COALESCE((SELECT MAX(id) FROM orders), 1));

INSERT INTO payments (id, order_id, amount, payment_method, status, paid_at) VALUES
(501, 101, 2565000.00, 'card', 'succeeded', '2026-12-01 12:05:00'),
(502, 102, 3100000.00, 'bank_transfer', 'succeeded', '2026-12-03 16:00:00'),
-- Anomaly 8: payment amount is less than order final_price (8,455,000 expected vs 8,000,000 paid)
(503, 104, 8000000.00, 'card', 'succeeded', '2026-12-08 17:15:00'),
-- Failed payment on order 106 (order is marked 'paid', but payment failed)
(504, 106, 3400000.00, 'card', 'failed', '2026-12-11 14:02:00');

SELECT setval(pg_get_serial_sequence('payments', 'id'), COALESCE((SELECT MAX(id) FROM payments), 1));
