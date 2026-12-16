-- Buổi 3
-- TODO 1: Refactor business report bằng CTE nhiều bước.
-- Revenue by category (completed orders)
WITH order_category AS (
	SELECT category_name, 
			oi.quantity, 
			oi.unit_price, 
			oi.discount_amount,
			o.status
	FROM core.orders o
	JOIN core.order_items oi ON oi.order_id=o.order_id
	JOIN core.products p ON p.product_id=oi.product_id
	JOIN core.categories c ON c.category_id=p.category_id
)
SELECT category_name,
       SUM(quantity * unit_price - discount_amount) AS revenue
FROM order_category	   
WHERE status = 'completed'
GROUP BY category_name
ORDER BY revenue DESC;

-- Top 10 customers
WITH customer_completed_orders AS (
	SELECT  c.customer_id, 
			c.full_name, 
			o.order_id, 
			o.order_total
	FROM core.customers c
	JOIN core.orders o ON o.customer_id=c.customer_id
	WHERE o.status='completed'
)
SELECT customer_id, full_name,
       COUNT(DISTINCT order_id) AS orders,
       SUM(order_total) AS revenue
FROM customer_completed_orders	   
GROUP BY customer_id, full_name
ORDER BY revenue DESC
LIMIT 10;

-- Payment success rate
WITH payment_stats AS (
    SELECT  COUNT(*) FILTER (WHERE payment_status = 'success') AS success_count,
            COUNT(*) AS total_count
    FROM core.payments
)
SELECT ROUND(100.0 * success_count / NULLIF(total_count, 0), 2) AS payment_success_rate_pct
FROM payment_stats;





-- TODO 2: Running revenue theo ngày.
WITH sum_date AS (
	SELECT  
		order_date::date AS date, 
		SUM(order_total) AS date_total
	FROM core.orders
	GROUP BY order_date::date
)
SELECT  
	date,
	date_total,
	SUM(date_total) OVER(
		ORDER BY date
	) AS running_revenue
FROM sum_date


-- TODO 3: DENSE_RANK product trong từng category.
SELECT 
	p.category_id,
	p.product_name,
	oi.product_id,
	SUM(oi.quantity * oi.unit_price - discount_amount) AS revenue,
	DENSE_RANK() OVER (
		PARTITION BY p.category_id
		ORDER BY SUM(oi.quantity * oi.unit_price - discount_amount) DESC
	) AS rank_category
FROM core.categories ct
JOIN core.products p
	ON ct.category_id = p.category_id
JOIN core.order_items oi
	ON p.product_id = oi.product_id
GROUP BY p.category_id, p.product_name, oi.product_id
ORDER BY P.category_id ASC, rank_category ASC


-- TODO 4: first_purchase, recency, frequency, monetary.
SELECT 
	customer_id, 
	MIN(order_date) AS first_purchase, 
	MAX(order_date) AS recency,
	COUNT(customer_id) AS frequency,
	SUM(order_total) AS monetary
FROM core.orders
GROUP BY customer_id
ORDER BY customer_id


-- TODO 5: cohort_month × activity_month.
WITH cohort_setup AS (
	SELECT customer_id,
		   DATE_TRUNC('month', MIN(order_date)) AS cohort_month
	FROM core.orders
	WHERE status = 'completed'
	GROUP BY customer_id
),
activity_setup AS (
	SELECT DISTINCT customer_id,
					DATE_TRUNC('month', order_date) AS activity_month
	FROM core.orders
	WHERE status = 'completed'
)
SELECT 	c.cohort_month,
		a.activity_month,
		COUNT(DISTINCT a.customer_id) AS retained_customers
FROM activity_setup a
JOIN cohort_setup c ON a.customer_id = c.customer_id
GROUP BY c.cohort_month, a.activity_month
ORDER BY c.cohort_month, a.activity_month;



-- Bonus 2.1
SELECT
	order_id,
	customer_id,
	order_date,
	SUM(order_total) OVER (ORDER BY DATE_TRUNC('month', order_date))
FROM core.orders
WHERE status = 'completed'

-- Bonus 2.2
WITH children_categories AS (
	SELECT
		p.category_id,
		ct.parent_category_id,
		SUM(oi.unit_price - discount_amount) AS revenue
	FROM core.order_items oi
	JOIN core.products p ON oi.product_id = p.product_id
	JOIN core.categories ct ON p.category_id = ct.category_id
	GROUP BY p.category_id, ct.parent_category_id
)
SELECT category_id, revenue 
FROM children_categories

UNION ALL

SELECT 
	parent_category_id AS category_id,
	SUM(revenue) AS revenue	
FROM children_categories 
GROUP BY parent_category_id
ORDER BY category_id



-- Bonus 2.3
WITH children_categories AS (
	SELECT
		ct.category_name,
		ct.parent_category_id,
		SUM(oi.unit_price - discount_amount) AS revenue
	FROM core.order_items oi
	JOIN core.products p ON oi.product_id = p.product_id
	JOIN core.categories ct ON p.category_id = ct.category_id
	GROUP BY ct.category_name, ct.parent_category_id
)

SELECT 
	cc.parent_category_id, 
	SUM(revenue) AS total
FROM children_categories cc
JOIN core.categories ct ON cc.category_name = ct.category_name
GROUP BY cc.parent_category_id
ORDER BY cc.parent_category_id
