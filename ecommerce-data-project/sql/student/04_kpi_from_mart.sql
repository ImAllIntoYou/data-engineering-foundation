-- KPI 1 total revenue by month
SELECT d.month, d.year, SUM(fs.revenue)
FROM mart.fact_sales fs 
JOIN mart.dim_date d ON fs.date_key = d.date_key
GROUP BY d.month, d.year
ORDER BY d.month, d.year

-- KPI 2 revenue by category
SELECT p.category_name, SUM(revenue)
FROM mart.fact_sales fs 
JOIN mart.dim_product p ON fs.product_key = p.product_sk
GROUP BY p.category_name

-- KPI 3 top 10 products by revenue
SELECT DISTINCT p.product_name, fs.revenue
FROM mart.fact_sales fs 
JOIN mart.dim_product p ON fs.product_key = p.product_sk
ORDER BY fs.revenue DESC
LIMIT 10

-- KPI 4 AOV
SELECT SUM(revenue)/COUNT(DISTINCT order_id) AS AOV
FROM mart.fact_sales 

-- KPI 5 customer count by region
SELECT province, COUNT (DISTINCT customer_sk) 
FROM mart.dim_customer
GROUP BY province
ORDER BY COUNT (DISTINCT customer_sk) DESC