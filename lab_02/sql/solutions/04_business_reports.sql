-- 04_business_reports.sql
SET search_path TO core, public;

-- Revenue by category (completed orders)
SELECT c.category_name,
       SUM(oi.quantity * oi.unit_price - oi.discount_amount) AS revenue
FROM orders o
JOIN order_items oi ON oi.order_id=o.order_id
JOIN products p ON p.product_id=oi.product_id
JOIN categories c ON c.category_id=p.category_id
WHERE o.status='completed'
GROUP BY c.category_name
ORDER BY revenue DESC;

-- Top 10 customers
SELECT c.customer_id, c.full_name,
       COUNT(DISTINCT o.order_id) AS orders,
       SUM(o.order_total) AS revenue
FROM customers c
JOIN orders o ON o.customer_id=c.customer_id
WHERE o.status='completed'
GROUP BY c.customer_id,c.full_name
ORDER BY revenue DESC
LIMIT 10;

-- Payment success rate
SELECT ROUND(100.0 * COUNT(*) FILTER (WHERE payment_status='success') / NULLIF(COUNT(*),0),2) AS payment_success_rate_pct
FROM payments;
