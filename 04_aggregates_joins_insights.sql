-- =====================================================
-- File 4: Aggregate functions, JOINs and business insights
-- Definitions
--   GMV (food sales)   = SUM of quantity * price on DELIVERED orders (view: order_totals.food_value)
--   Platform revenue   = commission_pct% of food value + delivery_fee
--   Cancellation rate  = cancelled orders / all orders
-- =====================================================
USE food_delivery_db;

-- ---------- A. AGGREGATE FUNCTIONS ----------

-- A1. Overall KPIs
SELECT COUNT(*)                                                         AS total_orders,
       SUM(status = 'Delivered')                                        AS delivered_orders,
       ROUND(100 * SUM(status = 'Cancelled') / COUNT(*), 1)             AS cancellation_rate_pct,
       ROUND(SUM(CASE WHEN status = 'Delivered' THEN food_value END), 2) AS gmv,
       ROUND(AVG(CASE WHEN status = 'Delivered' THEN food_value END), 2) AS avg_order_value,
       ROUND(AVG(delivery_minutes), 1)                                  AS avg_delivery_minutes,
       ROUND(AVG(rating), 2)                                            AS avg_rating
FROM order_totals;

-- A2. Platform revenue (commission + delivery fees)
SELECT ROUND(SUM(t.food_value * r.commission_pct / 100), 2) AS commission_revenue,
       ROUND(SUM(t.delivery_fee), 2)                        AS delivery_fee_revenue,
       ROUND(SUM(t.food_value * r.commission_pct / 100 + t.delivery_fee), 2) AS platform_revenue
FROM order_totals t
JOIN restaurants r ON r.restaurant_id = t.restaurant_id
WHERE t.status = 'Delivered';

-- A3. Price statistics per menu category
SELECT category,
       COUNT(*)                AS items,
       MIN(price)              AS cheapest,
       MAX(price)              AS most_expensive,
       ROUND(AVG(price), 2)    AS avg_price
FROM menu_items
GROUP BY category
ORDER BY avg_price DESC;

-- ---------- B. JOINS ----------

-- B1. INNER JOIN: order details with customer, restaurant and item
SELECT o.order_id, o.order_datetime,
       CONCAT(c.first_name, ' ', c.last_name) AS customer,
       r.restaurant_name, m.item_name, oi.quantity
FROM orders o
JOIN customers c    ON c.customer_id   = o.customer_id
JOIN restaurants r  ON r.restaurant_id = o.restaurant_id
JOIN order_items oi ON oi.order_id     = o.order_id
JOIN menu_items m   ON m.item_id       = oi.item_id
ORDER BY o.order_datetime
LIMIT 20;

-- B2. LEFT JOIN: customers who signed up but never ordered
SELECT c.customer_id, c.first_name, c.last_name, c.city, c.membership
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL;

-- B3. LEFT JOIN: menu items that were never ordered
SELECT r.restaurant_name, m.item_name, m.price
FROM menu_items m
JOIN restaurants r ON r.restaurant_id = m.restaurant_id
LEFT JOIN order_items oi ON oi.item_id = m.item_id
WHERE oi.order_item_id IS NULL;

-- ---------- C. BUSINESS INSIGHTS ----------

-- C1. Monthly order volume and GMV
SELECT DATE_FORMAT(order_datetime, '%Y-%m')                                  AS month,
       COUNT(*)                                                              AS orders,
       ROUND(SUM(CASE WHEN status = 'Delivered' THEN food_value END), 2)     AS gmv
FROM order_totals
GROUP BY DATE_FORMAT(order_datetime, '%Y-%m')
ORDER BY month;

-- C2. Top 5 restaurants by GMV
SELECT r.restaurant_name, r.cuisine, r.city,
       COUNT(*)                   AS delivered_orders,
       ROUND(SUM(t.food_value), 2) AS gmv,
       ROUND(AVG(t.rating), 2)     AS avg_rating
FROM order_totals t
JOIN restaurants r ON r.restaurant_id = t.restaurant_id
WHERE t.status = 'Delivered'
GROUP BY r.restaurant_id, r.restaurant_name, r.cuisine, r.city
ORDER BY gmv DESC
LIMIT 5;

-- C3. Cuisine performance
SELECT r.cuisine,
       COUNT(*)                    AS delivered_orders,
       ROUND(SUM(t.food_value), 2) AS gmv,
       ROUND(AVG(t.food_value), 2) AS avg_order_value,
       ROUND(AVG(t.rating), 2)     AS avg_rating
FROM order_totals t
JOIN restaurants r ON r.restaurant_id = t.restaurant_id
WHERE t.status = 'Delivered'
GROUP BY r.cuisine
ORDER BY gmv DESC;

-- C4. Top 10 best-selling menu items by units
SELECT m.item_name, r.restaurant_name, SUM(oi.quantity) AS units_sold,
       ROUND(SUM(oi.quantity * m.price), 2) AS sales
FROM order_items oi
JOIN orders o      ON o.order_id      = oi.order_id
JOIN menu_items m  ON m.item_id       = oi.item_id
JOIN restaurants r ON r.restaurant_id = m.restaurant_id
WHERE o.status = 'Delivered'
GROUP BY m.item_id, m.item_name, r.restaurant_name
ORDER BY units_sold DESC
LIMIT 10;

-- C5. Top 10 customers by spend
SELECT c.customer_id, CONCAT(c.first_name, ' ', c.last_name) AS customer,
       c.city, c.membership,
       COUNT(*)                    AS orders,
       ROUND(SUM(t.food_value), 2) AS total_spent
FROM order_totals t
JOIN customers c ON c.customer_id = t.customer_id
WHERE t.status = 'Delivered'
GROUP BY c.customer_id, c.first_name, c.last_name, c.city, c.membership
ORDER BY total_spent DESC
LIMIT 10;

-- C6. Peak ordering hours
SELECT HOUR(order_datetime) AS hour_of_day,
       COUNT(*)             AS orders
FROM orders
GROUP BY HOUR(order_datetime)
ORDER BY orders DESC
LIMIT 6;

-- C7. Busiest day of the week
SELECT DAYNAME(order_datetime) AS weekday,
       COUNT(*)                AS orders
FROM orders
GROUP BY DAYNAME(order_datetime)
ORDER BY orders DESC;

-- C8. City performance: volume, GMV and delivery speed
SELECT r.city,
       COUNT(*)                          AS orders,
       ROUND(SUM(CASE WHEN t.status = 'Delivered' THEN t.food_value END), 2) AS gmv,
       ROUND(AVG(t.delivery_minutes), 1) AS avg_delivery_minutes,
       ROUND(100 * SUM(t.status = 'Cancelled') / COUNT(*), 1) AS cancellation_rate_pct
FROM order_totals t
JOIN restaurants r ON r.restaurant_id = t.restaurant_id
GROUP BY r.city
ORDER BY gmv DESC;

-- C9. Delivery partner performance (minimum 10 deliveries)
SELECT p.partner_name, p.city, p.vehicle_type,
       COUNT(*)                        AS deliveries,
       ROUND(AVG(o.delivery_minutes), 1) AS avg_minutes,
       ROUND(AVG(o.rating), 2)           AS avg_rating
FROM orders o
JOIN delivery_partners p ON p.partner_id = o.partner_id
WHERE o.status = 'Delivered'
GROUP BY p.partner_id, p.partner_name, p.city, p.vehicle_type
HAVING COUNT(*) >= 10
ORDER BY avg_minutes;

-- C10. Does delivery time affect customer rating?
SELECT CASE WHEN delivery_minutes <= 30 THEN '1) Up to 30 min'
            WHEN delivery_minutes <= 45 THEN '2) 31-45 min'
            ELSE '3) Over 45 min' END AS delivery_bucket,
       COUNT(*)                 AS orders,
       ROUND(AVG(rating), 2)    AS avg_rating
FROM orders
WHERE status = 'Delivered'
GROUP BY delivery_bucket
ORDER BY delivery_bucket;

-- C11. Gold vs Free members: order value and frequency
SELECT c.membership,
       COUNT(DISTINCT c.customer_id)                  AS customers,
       COUNT(*)                                       AS orders,
       ROUND(AVG(t.food_value), 2)                    AS avg_order_value,
       ROUND(COUNT(*) / COUNT(DISTINCT c.customer_id), 1) AS orders_per_customer
FROM order_totals t
JOIN customers c ON c.customer_id = t.customer_id
WHERE t.status = 'Delivered'
GROUP BY c.membership;

-- C12. Cancellation rate by payment method
SELECT payment_method,
       COUNT(*) AS orders,
       ROUND(100 * SUM(status = 'Cancelled') / COUNT(*), 1) AS cancellation_rate_pct
FROM orders
GROUP BY payment_method
ORDER BY cancellation_rate_pct DESC;

-- C13. Month-over-month GMV growth (window function, MySQL 8+)
WITH monthly AS (
    SELECT DATE_FORMAT(order_datetime, '%Y-%m') AS month,
           SUM(food_value)                      AS gmv
    FROM order_totals
    WHERE status = 'Delivered'
    GROUP BY DATE_FORMAT(order_datetime, '%Y-%m')
)
SELECT month,
       ROUND(gmv, 2) AS gmv,
       ROUND(100 * (gmv - LAG(gmv) OVER (ORDER BY month)) / LAG(gmv) OVER (ORDER BY month), 1) AS mom_growth_pct
FROM monthly
ORDER BY month;
