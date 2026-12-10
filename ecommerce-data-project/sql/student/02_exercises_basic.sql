-- Buổi 2: 10 business questions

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
GROUP BY c.customer_id
ORDER BY revenue
LIMIT 10
-- 10 dòng


-- TODO 7: Top 10 products theo quantity
SELECT  product_id, 
		SUM(quantity) AS total
FROM core.order_items
GROUP BY product_id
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
