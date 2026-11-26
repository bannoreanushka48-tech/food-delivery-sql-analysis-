-- =====================================================
-- Week 3: Business Data Analysis Using SQL
-- Project: Food Delivery Analytics (MySQL 8.x)
-- File 1: Database, tables and a helper view
-- =====================================================

DROP DATABASE IF EXISTS food_delivery_db;
CREATE DATABASE food_delivery_db;
USE food_delivery_db;

CREATE TABLE customers (
    customer_id  INT PRIMARY KEY AUTO_INCREMENT,
    first_name   VARCHAR(50)  NOT NULL,
    last_name    VARCHAR(50)  NOT NULL,
    email        VARCHAR(100) NOT NULL UNIQUE,
    city         VARCHAR(50)  NOT NULL,
    signup_date  DATE         NOT NULL,
    membership   VARCHAR(10)  NOT NULL DEFAULT 'Free'   -- Free / Gold (Gold = free delivery)
);

CREATE TABLE restaurants (
    restaurant_id   INT PRIMARY KEY AUTO_INCREMENT,
    restaurant_name VARCHAR(100) NOT NULL,
    cuisine         VARCHAR(50)  NOT NULL,
    city            VARCHAR(50)  NOT NULL,
    rating          DECIMAL(2,1),
    commission_pct  INT NOT NULL                       -- % of food value the platform keeps
);

CREATE TABLE menu_items (
    item_id        INT PRIMARY KEY AUTO_INCREMENT,
    restaurant_id  INT NOT NULL,
    item_name      VARCHAR(100)  NOT NULL,
    category       VARCHAR(30)   NOT NULL,             -- Main / Starter / Bread / Dessert / Beverage
    price          DECIMAL(10,2) NOT NULL,
    cost_price     DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (restaurant_id) REFERENCES restaurants(restaurant_id)
);

CREATE TABLE delivery_partners (
    partner_id    INT PRIMARY KEY AUTO_INCREMENT,
    partner_name  VARCHAR(50) NOT NULL,
    city          VARCHAR(50) NOT NULL,
    vehicle_type  VARCHAR(20)
);

CREATE TABLE orders (
    order_id         INT PRIMARY KEY AUTO_INCREMENT,
    customer_id      INT         NOT NULL,
    restaurant_id    INT         NOT NULL,
    partner_id       INT         NOT NULL,
    order_datetime   DATETIME    NOT NULL,
    status           VARCHAR(20) NOT NULL,             -- Delivered / Cancelled
    payment_method   VARCHAR(30),
    delivery_fee     DECIMAL(6,2) NOT NULL DEFAULT 0,
    delivery_minutes INT,                              -- NULL when cancelled
    rating           INT,                              -- 1-5, NULL when cancelled
    FOREIGN KEY (customer_id)   REFERENCES customers(customer_id),
    FOREIGN KEY (restaurant_id) REFERENCES restaurants(restaurant_id),
    FOREIGN KEY (partner_id)    REFERENCES delivery_partners(partner_id)
);

CREATE TABLE order_items (
    order_item_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id      INT NOT NULL,
    item_id       INT NOT NULL,
    quantity      INT NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    FOREIGN KEY (item_id)  REFERENCES menu_items(item_id)
);

CREATE INDEX idx_orders_datetime ON orders(order_datetime);
CREATE INDEX idx_orders_customer ON orders(customer_id);

-- Helper view: one row per order with its food value (items only) and number of items.
-- GMV in this project = food_value of Delivered orders.
CREATE VIEW order_totals AS
SELECT o.order_id, o.customer_id, o.restaurant_id, o.partner_id, o.order_datetime,
       o.status, o.payment_method, o.delivery_fee, o.delivery_minutes, o.rating,
       SUM(oi.quantity * m.price) AS food_value,
       SUM(oi.quantity)           AS items_count
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
JOIN menu_items m   ON m.item_id   = oi.item_id
GROUP BY o.order_id, o.customer_id, o.restaurant_id, o.partner_id, o.order_datetime,
         o.status, o.payment_method, o.delivery_fee, o.delivery_minutes, o.rating;
