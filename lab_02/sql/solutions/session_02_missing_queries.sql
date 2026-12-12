-- Instructor supplement for Lab 2. Run after loading the seed baseline.
-- Covers TODO 1, 2, 3, 7, 9, 10 in sql/student/02_exercises_basic.sql.
-- TODO 4, 5, 6, 8 are covered by sql/solutions/03_basic_queries.sql
-- and sql/solutions/04_business_reports.sql in the instructor pack.

-- TODO 1: Active customers by city.
SELECT COALESCE(city, '(unknown)') AS city, COUNT(*) AS active_customers
FROM core.customers
WHERE status = 'active'
GROUP BY COALESCE(city, '(unknown)')
ORDER BY active_customers DESC, city;

-- TODO 2: Ten most expensive products.
SELECT product_id, product_name, unit_price
FROM core.products
ORDER BY unit_price DESC, product_id
LIMIT 10;

-- TODO 3: Orders by date and status.
SELECT order_date::date AS order_day, status, COUNT(*) AS order_count
FROM core.orders
GROUP BY order_date::date, status
ORDER BY order_day, status;

-- TODO 7: Top ten products by quantity in completed orders.
SELECT p.product_id, p.product_name, SUM(oi.quantity) AS units_sold
FROM core.order_items oi
JOIN core.orders o ON o.order_id = oi.order_id
JOIN core.products p ON p.product_id = oi.product_id
WHERE o.status = 'completed'
GROUP BY p.product_id, p.product_name
ORDER BY units_sold DESC, p.product_id
LIMIT 10;

-- TODO 9: Revenue by channel for completed orders.
SELECT channel, COUNT(*) AS completed_orders,
       SUM(order_total) AS revenue
FROM core.orders
WHERE status = 'completed'
GROUP BY channel
ORDER BY revenue DESC, channel;

-- TODO 10: Reconcile completed order totals with item net amounts.
WITH order_totals AS (
  SELECT COALESCE(SUM(order_total), 0) AS amount
  FROM core.orders
  WHERE status = 'completed'
), item_totals AS (
  SELECT COALESCE(SUM(oi.quantity * oi.unit_price - oi.discount_amount), 0) AS amount
  FROM core.order_items oi
  JOIN core.orders o ON o.order_id = oi.order_id
  WHERE o.status = 'completed'
)
SELECT o.amount AS completed_order_total,
       i.amount AS completed_item_net,
       o.amount - i.amount AS difference
FROM order_totals o CROSS JOIN item_totals i;
