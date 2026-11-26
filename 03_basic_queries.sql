-- =====================================================
-- File 3: Basic queries - SELECT, WHERE, ORDER BY, GROUP BY
-- =====================================================
USE food_delivery_db;

-- 1. Preview the tables
SELECT * FROM restaurants;
SELECT * FROM menu_items LIMIT 10;
SELECT * FROM orders     LIMIT 10;

-- 2. WHERE: Gold members living in Pune
SELECT customer_id, first_name, last_name, signup_date
FROM customers
WHERE city = 'Pune' AND membership = 'Gold';

-- 3. WHERE: highly rated restaurants (4.4 and above)
SELECT restaurant_name, cuisine, city, rating
FROM restaurants
WHERE rating >= 4.4;

-- 4. WHERE + BETWEEN: orders placed in January 2025
SELECT order_id, customer_id, order_datetime, status
FROM orders
WHERE order_datetime BETWEEN '2025-01-01 00:00:00' AND '2025-01-31 23:59:59';

-- 5. WHERE + IN and LIKE: cancelled orders paid by UPI or wallet, then restaurants with 'Biryani' in the name
SELECT order_id, payment_method, order_datetime
FROM orders
WHERE status = 'Cancelled' AND payment_method IN ('UPI', 'Wallet');

SELECT restaurant_name, city FROM restaurants WHERE restaurant_name LIKE '%Biryani%';

-- 6. WHERE + IS NOT NULL: slow deliveries (over 45 minutes)
SELECT order_id, restaurant_id, delivery_minutes
FROM orders
WHERE delivery_minutes IS NOT NULL AND delivery_minutes > 45
ORDER BY delivery_minutes DESC;

-- 7. ORDER BY: menu items by price, highest first
SELECT item_name, category, price
FROM menu_items
ORDER BY price DESC
LIMIT 10;

-- 8. GROUP BY: restaurants per cuisine
SELECT cuisine, COUNT(*) AS restaurants
FROM restaurants
GROUP BY cuisine
ORDER BY restaurants DESC;

-- 9. GROUP BY: orders per status and per payment method
SELECT status, COUNT(*) AS total_orders FROM orders GROUP BY status;

SELECT payment_method, COUNT(*) AS total_orders
FROM orders
GROUP BY payment_method
ORDER BY total_orders DESC;

-- 10. GROUP BY + HAVING: customers with 8 or more orders
SELECT customer_id, COUNT(*) AS total_orders
FROM orders
GROUP BY customer_id
HAVING COUNT(*) >= 8
ORDER BY total_orders DESC;
