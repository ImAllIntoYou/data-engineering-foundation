Business question 1
SELECT to_char(order_date, 'YYYY-MM') AS month, 
	   SUM(order_total) AS revenue
FROM core.orders
WHERE to_char(order_date, 'YYYY-MM') = '2026-07'
GROUP BY 1
-- 0 dòng => Revenue = 0


Business question 2
SELECT 	c.customer_id,
		full_name,
		SUM(o.order_total) AS revenue
FROM core.customers c 
JOIN core.orders o 
    ON o.customer_id = c.customer_id
GROUP BY 1
ORDER BY revenue
LIMIT 1
-- "CUS000343"	"Scott Jackson"	551000.00


Business question 3
WITH all_orders AS (
	SELECT  ct.category_id, 
			parent_category_id, 
			o.order_id
	FROM core.categories ct
	JOIN core.products p
		ON ct.category_id = p.category_id
	JOIN core.order_items oi
		ON p.product_id = oi.product_id
	JOIN core.orders o
		ON oi.order_id = o.order_id
),
category_include_parent AS (
	SELECT  category_id, 
			COUNT(category_id) AS order_count
	FROM all_orders 
	GROUP BY category_id
	
	UNION ALL
	
	SElECT  parent_category_id AS category_id, 
			COUNT(parent_category_id) AS order_count
	FROM all_orders
	GROUP BY parent_category_id
)
SELECT category_id, order_count
FROM category_include_parent
ORDER BY order_count DESC
LIMIT 1
-- "CAT003"	2901


Business question 4
SELECT AVG(order_total) FROM core.orders
-- 12341286.400000000000


Business question 5
SELECT customer_id, COUNT(*) AS num_of_orders
FROM core.orders
GROUP BY customer_id
HAVING COUNT(*) > 3
-- 719 dòng