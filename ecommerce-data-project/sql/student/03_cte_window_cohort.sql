-- 1.1 tính total spending mỗi customer
WITH total_spending_per_customer AS (
	SELECT customer_id, SUM(order_total) AS total 
	FROM core.orders
	GROUP BY customer_id
)
SELECT 
	customer_id, 
	total
FROM total_spending_per_customer
ORDER BY total DESC
LIMIT 10 

-- 1.2 phân tằng Low Medium High bằng CASE WHEN trên CTE
WITH customer_total AS (
	SELECT 
		customer_id, 
		SUM(order_total) AS total_spending
	FROM core.orders
	GROUP BY customer_id
)
SELECT
	customer_id,
	total_spending,
	CASE 
		WHEN total_spending < 500 THEN 'Low'
		WHEN total_spending <= 2000 THEN 'Medium'
		ELSE 'High'
	END AS segment
FROM customer_total

-- 1.3 CTE orders_per_customer đếm số orders → CTE customer_stats tính MAX/AVG từ CTE trên).
WITH customer_order_count AS (
	SELECT 
		customer_id, 
		COUNT(customer_id) AS order_count
	FROM core.orders
	GROUP BY customer_id
), find_max_avg AS (
	SELECT 
		MAX(order_count) AS highest_order_customer,
		AVG(order_count) AS average_order_customer
	FROM customer_order_count
)

-- 1.4 tính AOV từng customer
WITH customer_aov AS (
    SELECT 
        customer_id, 
        SUM(order_total) AS total_spending,
        COUNT(order_id) AS order_count
    FROM core.orders
    GROUP BY customer_id
)
SELECT 
	customer_id,
	total_spending / order_count
FROM customer_aov

-- 1.5 
-- WITH first_orders AS (
-- 	SELECT 
-- 		customer_id,
-- 		DATE_TRUNC('month', MIN(order_date)) AS cohort_month
-- 	FROM core.orders
--	WHERE status = 'completed'
-- 	GROUP BY customer_id
-- ), 
-- cohort_orders AS (
-- 	SELECT 
-- 		f.cohort_month,
-- 		o.customer_id,
-- 		(EXTRACT(YEAR FROM o.order_date) * 12 + EXTRACT(MONTH FROM o.order_date))
--       	 - (EXTRACT(YEAR FROM f.cohort_month) * 12 + EXTRACT(MONTH FROM f.cohort_month)) AS month_no
-- 	FROM core.orders o
-- 	JOIN first_orders f ON o.customer_id = f.customer_id
-- )
-- SELECT 
-- 	cohort_month, 
-- 	month_no, 
-- 	COUNT(DISTINCT customer_id) AS customers 
-- FROM cohort_orders
-- GROUP BY cohort_month, month_no
-- ORDER BY cohort_month, month_no


-- 1.6 rank customers
SELECT
	customer_id,
	total_spent,
	ROW_NUMBER() OVER (ORDER BY total_spent DESC) AS rank
FROM (SELECT customer_id, SUM(order_total) AS total_spent
FROM core.orders
GROUP BY customer_id)

-- 1.7
SELECT
	customer_id,
	total_spent,
	RANK() OVER (ORDER BY total_spent DESC) AS rank
FROM (SELECT customer_id, SUM(order_total) AS total_spent
FROM core.orders
GROUP BY customer_id)
LIMIT 3

SELECT
	customer_id,
	total_spent,
	DENSE_RANK() OVER (ORDER BY total_spent DESC) AS rank
FROM (SELECT customer_id, SUM(order_total) AS total_spent
FROM core.orders
GROUP BY customer_id)
LIMIT 3
-- Có đồng hạng không nhảy số

-- 1.8 số thứ tự order mỗi customer
SELECT
	order_id,
	customer_id,
	order_date,
	ROW_NUMBER() OVER (
		PARTITION BY customer_id 
		ORDER BY order_date)
FROM core.orders

-- 1.9 so sanh order_total với order trước đó và sau đó của mỗi customer
SELECT
	order_id,
	customer_id,
	order_date,
	order_total,
	LAG(order_total) OVER (PARTITION BY customer_id ORDER BY order_date),
	order_total - LAG(order_total) OVER (PARTITION BY customer_id ORDER BY order_date) AS delta
FROM core.orders

SELECT
	order_id,
	customer_id,
	order_date,
	order_total,
	LEAD(order_total) OVER (PARTITION BY customer_id ORDER BY order_date),
	LEAD(order_total) OVER (PARTITION BY customer_id ORDER BY order_date) - order_total AS delta
FROM core.orders

-- 1.10 running total cumulative revenue
SELECT
	order_id,
	customer_id,
	order_date,
	order_total,
	SUM(order_total) OVER (ORDER BY order_date) AS running_total
FROM core.orders

-- Query RFM
SELECT
	customer_id,
	(SELECT MAX(order_date)::date FROM core.orders) - MAX(order_date)::date AS Recency,
	COUNT(order_id) AS Frequency,
	SUM(order_total) AS Monetary
FROM core.orders
GROUP BY customer_id
ORDER BY customer_id

-- Cohort
WITH first_orders AS (
	SELECT 
		customer_id,
		DATE_TRUNC('month', MIN(order_date)) AS cohort_month
	FROM core.orders
	GROUP BY customer_id
), 
cohort_orders AS (
	SELECT 
		f.cohort_month,
		o.customer_id,
		(EXTRACT(YEAR FROM o.order_date) * 12 + EXTRACT(MONTH FROM o.order_date))
      	 - (EXTRACT(YEAR FROM f.cohort_month) * 12 + EXTRACT(MONTH FROM f.cohort_month)) AS month_no
	FROM core.orders o
	JOIN first_orders f ON o.customer_id = f.customer_id
)
SELECT 
	cohort_month::date AS cohort_month,
	COUNT(DISTINCT customer_id) AS customer_no,
	ROUND(100.0 * COUNT(DISTINCT customer_id) FILTER (WHERE month_no = 0)
      / COUNT(DISTINCT customer_id) FILTER (WHERE month_no = 0), 1) AS m0,
	ROUND(100.0 * COUNT(DISTINCT customer_id) FILTER (WHERE month_no = 1)
      / COUNT(DISTINCT customer_id) FILTER (WHERE month_no = 0), 1) AS m1,
	ROUND(100.0 * COUNT(DISTINCT customer_id) FILTER (WHERE month_no = 2)
      / COUNT(DISTINCT customer_id) FILTER (WHERE month_no = 0), 1) AS m2,
	ROUND(100.0 * COUNT(DISTINCT customer_id) FILTER (WHERE month_no = 3)
      / COUNT(DISTINCT customer_id) FILTER (WHERE month_no = 0), 1) AS m3,
	ROUND(100.0 * COUNT(DISTINCT customer_id) FILTER (WHERE month_no = 4)
      / COUNT(DISTINCT customer_id) FILTER (WHERE month_no = 0), 1) AS m4,
	ROUND(100.0 * COUNT(DISTINCT customer_id) FILTER (WHERE month_no = 5)
      / COUNT(DISTINCT customer_id) FILTER (WHERE month_no = 0), 1) AS m5
FROM cohort_orders
GROUP BY cohort_month
ORDER BY cohort_month


-- Bonus RFM
WITH rfm_base AS (
    SELECT 
        customer_id,
        (SELECT MAX(order_date)::date FROM core.orders) - MAX(order_date)::date AS recency,
        COUNT(DISTINCT order_id)                                                AS frequency,
        SUM(order_total)                                                        AS monetary
    FROM core.orders
    WHERE status = 'completed'
    GROUP BY customer_id
) 
SELECT 
	*,
	CONCAT(r_score, f_score, m_score) AS rfm_score
FROM (
	SELECT 
	    customer_id,
	    recency,
	    frequency,
	    monetary,
	    NTILE(5) OVER (ORDER BY recency DESC)   AS r_score,  -- smallest recency = 5
	    NTILE(5) OVER (ORDER BY frequency ASC)  AS f_score,  -- largest frequency = 5
	    NTILE(5) OVER (ORDER BY monetary ASC)   AS m_score   -- largest monetary = 5
	FROM rfm_base
);

-- Bonus timeseries
WITH month_total AS (
	SELECT
		customer_id,
		DATE_TRUNC('month', order_date)::date AS month,
		SUM(order_total) AS revenue
	FROM core.orders
	GROUP BY month, customer_id
	ORDER BY customer_id, month
), 
last_month AS (
	SELECT *,
		LAG(revenue) OVER (PARTITION BY customer_id ORDER BY month) AS prev_month
	FROM month_total
)
SELECT *,
	ROUND(100.0 * ((revenue - prev_month) / prev_month), 1) AS MoM_growth
FROM last_month