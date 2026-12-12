-- 03_basic_queries.sql
SET search_path TO core, public;

-- 1. Khách hàng active tại Hanoi
SELECT customer_id, full_name, customer_segment
FROM customers
WHERE status='active' AND city='Hanoi'
ORDER BY customer_id
LIMIT 20;

-- 2. Sản phẩm active giá trên 2 triệu
SELECT product_id, product_name, unit_price
FROM products
WHERE status='active' AND unit_price >= 2000000
ORDER BY unit_price DESC;

-- 3. Số đơn và doanh thu theo trạng thái
SELECT status, COUNT(*) AS total_orders, SUM(order_total) AS order_value
FROM orders
GROUP BY status
ORDER BY total_orders DESC;

-- 4. Doanh thu completed theo tháng
SELECT date_trunc('month', order_date)::date AS month,
       COUNT(*) AS orders,
       SUM(order_total) AS revenue,
       AVG(order_total) AS aov
FROM orders
WHERE status='completed'
GROUP BY 1
ORDER BY 1;
