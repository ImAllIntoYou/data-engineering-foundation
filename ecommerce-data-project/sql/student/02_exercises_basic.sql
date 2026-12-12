-- Buổi 2: 10 business questions

-- Phần 1: Bắt buộc
-- 1.1
-- Q1 - SELECT with filtering
SELECT order_id, customer_id, order_date, order_total
FROM core.orders
WHERE order_total > 100
-- Q2 - NULL handling
SELECT c.customer_id, full_name, email, phone, city
FROM core.customers c
LEFT JOIN core.orders o ON c.customer_id = o.customer_id
WHERE order_id IS NULL
-- Q3 - ORDER BY
SELECT 	c.customer_id, 
		full_name, 
		email, 
		phone, 
		city, 
		SUM(o.order_total) AS total_spendings
FROM core.orders o
JOIN core.customers c ON c.customer_id = o.customer_id
GROUP BY c.customer_id
ORDER BY SUM(order_total) DESC
-- Q4 - COUNT/DISTINCT
SELECT COUNT(DISTINCT customer_id) FROM core.orders
-- Q5 LIMIT
SELECT order_id, customer_id, order_date, order_total
FROM core.orders
ORDER BY order_date DESC
LIMIT 5


-- 1.2 Aggregate & Grouping
-- Q6
SELECT (EXTRACT(MONTH FROM order_date)) AS month,
		SUM(order_total) AS total_revenue
FROM core.orders
GROUP BY (EXTRACT(MONTH FROM order_date))
ORDER BY month ASC
-- Q7
SELECT customer_id, AVG(order_total) AS aov
FROM core.orders
GROUP BY customer_id
-- Q8
SELECT status, COUNT(*) AS number_of_orders
FROM core.orders
GROUP BY status
-- Q9, Q10
WITH category_not_include_parent AS (
	SELECT  ct.category_id,
			 ct.parent_category_id,
		     SUM(oi.unit_price - oi.discount_amount) AS final_price
	FROM core.categories ct
	JOIN core.products p 
        ON ct.category_id = p.category_id
	JOIN core.order_items oi 
        ON p.product_id = oi.product_id
	GROUP BY 1
),
combined AS (
	SELECT category_id, final_price
	FROM category_not_include_parent 
	
	UNION ALL 
	
	SELECT  parent_category_id AS category_id, 
			SUM(final_price) AS final_price
	FROM category_not_include_parent
	GROUP BY parent_category_id
)
SELECT category_id, final_price
FROM combined
WHERE final_price > 1000
ORDER BY category_id;




-- 1.3 JOIN operations
-- Q11
SELECT 	orders_id, 
		customer_id, 
		order_date, 
		order_total, 
		full_name AS customer_name, 
		email AS customer_email
FROM core.orders o
JOIN core.customers c
	ON o.customer_id = c.customer_id
-- Q12
SELECT 	oi.order_item_id, 
		oi.order_id, 
		oi.product_id, 
		oi.quantity, 
		oi.unit_price, 
		p.product_name,
		p.unit_price AS product_unit_price
FROM core.orders_items oi
JOIN core.products p
	ON oi.product_id = p.product_id
-- Q13
SELECT 	payment_id, 
		pay.order_id, 
		pay.payment_status, 
		pay.payment_date, 
		oi.order_item_id, 
		oi.product_id, 
		oi.quantity, 
		oi.unit_price
FROM core.payments pay
LEFT JOIN core.order_items oi
	ON pay.order_id = oi.order_id
WHERE oi.order_item_id IS NULL
-- Q14
SELECT 	p.product_id, 
		p.product_name, 
		p.unit_price, 
		p.cost_price, 
		p.status, 
		oi.order_item_id, 
		oi.order_id, 
		oi.quantity
FROM core.products p 
LEFT JOIN core.order_items oi
	ON p.product_id = oi.product_id
WHERE oi.order_item_id IS NULL
-- Q15
SELECT 	order_id, 
		SUM(unit_price * quantity) - SUM(discount_amount) AS total_amount,
FROM core.order_items
GROUP BY order_id
LIMIT 10

SELECT order_id, order_total FROM core.orders LIMIT 10







-- TODO 1: Tổng số khách hàng active theo city
SELECT  city, 
        COUNT(*) AS number_of_active_customers
FROM core.customers 
WHERE status = 'active'
GROUP BY 1
ORDER BY COUNT(*) DESC
-- 10 dòng


-- TODO 2: Top 10 sản phẩm có unit_price cao nhất
SELECT  product_id, 
        product_name, 
        unit_price
FROM core.products
ORDER BY unit_price DESC
LIMIT 10
-- 10 dòng


-- TODO 3: Số đơn theo ngày và status
SELECT  created_at::date, 
        updated_at::date, 
        status, 
        COUNT(*) AS number_of_orders
FROM core.orders
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3
-- 1351 dòng

-- TODO 4: Revenue/AOV của completed orders theo tháng
SELECT to_char(created_at, 'YYYY-MM') AS month, 
	   SUM(order_total) AS revenue,
	   AVG(order_total) AS average_order_value
FROM core.orders
WHERE status = 'completed'
GROUP BY 1
ORDER BY 1 ASC 
-- 6 dòng

-- TODO 5: Revenue theo category
WITH TempTable AS 
	(SELECT  ct.category_id,
			 ct.parent_category_id,
		     SUM(oi.unit_price - oi.discount_amount) AS final_price
	FROM core.categories ct
	JOIN core.products p 
        ON ct.category_id = p.category_id
	JOIN core.order_items oi 
        ON p.product_id = oi.product_id
	GROUP BY 1)

SELECT category_id, final_price
FROM TempTable 

UNION ALL 

SELECT  parent_category_id AS category_id, 
		SUM(final_price) AS final_price
FROM TempTable
GROUP BY parent_category_id

ORDER BY category_id
-- 20 dòng



-- TODO 6: Top 10 customers theo revenue
SELECT 	c.customer_id,
		full_name,
		email,
		phone,
		city,
		SUM(o.order_total) AS revenue
FROM core.customers c 
JOIN core.orders o 
    ON o.customer_id = c.customer_id
GROUP BY 1
ORDER BY revenue
LIMIT 10
-- 10 dòng


-- TODO 7: Top 10 products theo quantity
SELECT  product_id, 
		SUM(quantity) AS total
FROM core.order_items
GROUP BY 1
ORDER BY total DESC
LIMIT 10
-- 10 dòng

-- TODO 8: Payment success rate
SELECT 
round((SELECT COUNT(*) FROM core.payments 
			WHERE payment_status = 'success')::numeric
	/ (SELECT COUNT(*) FROM core.payments), 4) 
AS success_rate
-- 0.8977

-- TODO 9: Revenue theo channel
SELECT  channel, 
		SUM(order_total) AS revenue
FROM core.orders
GROUP BY channel
-- 3 dòng

-- TODO 10: Đối soát SUM(order_total) với tổng item net amount
SELECT SUM(order_total) FROM core.orders  -- 61706432000.00

SELECT SUM(unit_price * quantity) - SUM(discount_amount) FROM core.order_items
-- 61706432000.00
