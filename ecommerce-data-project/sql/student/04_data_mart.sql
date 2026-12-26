-- Grain: one row per order_item. Goal is to easily calculate revenue per category/product.
CREATE SCHEMA IF NOT EXISTS mart;
SET search_path TO mart, core, public;

-- =====================================================================
-- STAR SCHEMA: SALES MART
-- Grain of Fact_Sales: one row per order line (one product in one order).
-- Source: core.orders (+ order items)
-- =====================================================================

-- DIM_DATE: calendar dimension, one row per day.
-- date_key is a smart key in yyyymmdd format (e.g. 20261217).
CREATE TABLE IF NOT EXISTS mart.Dim_Date (
    date_key     INT PRIMARY KEY,                 -- yyyymmdd
    full_date    DATE NOT NULL UNIQUE,            -- DATE, not TIMESTAMPTZ: the grain is a day
    day          INT,
    day_name     VARCHAR(10),                    -- 'Monday', 'Tuesday'...
    day_of_week  INT,                    -- 1 = Monday ... 7 = Sunday (ISO)
    month        INT,
    month_name   VARCHAR(10),
    quarter      INT,
    week_of_year INTEGER,                    -- 1-53 (ISO)
    year         INT,                    -- 4-digit year
    

    CONSTRAINT chk_month       CHECK (month BETWEEN 1 AND 12),
    CONSTRAINT chk_quarter     CHECK (quarter BETWEEN 1 AND 4),
    CONSTRAINT chk_day_of_week CHECK (day_of_week BETWEEN 1 AND 7)
);

-- DIM_CUSTOMER: who bought.
-- customer_sk is the warehouse surrogate key; customer_id is the source (business) key.
-- age_group and province can change over time. Overwrite them (SCD Type 1)
-- or add valid_from / valid_to / is_current columns (SCD Type 2) if history matters.
CREATE TABLE IF NOT EXISTS mart.Dim_Customer (
    customer_sk    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id    VARCHAR(12) UNIQUE NOT NULL,
    customer_name  VARCHAR(255) NOT NULL,
    email          VARCHAR(150) NOT NULL,
    age_group      VARCHAR(50),          -- e.g. '18-24', '25-34'
    gender         VARCHAR(20),
    province       VARCHAR(50) NOT NULL,
    is_current     BOOLEAN DEFAULT TRUE
);

-- DIM_PRODUCT: what was sold.
-- unit_price here is the CURRENT list price. The price actually charged
-- is stored in Fact_Sales.unit_price, because list prices change over time.
CREATE TABLE IF NOT EXISTS mart.Dim_Product (
    product_sk     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id     VARCHAR(12) UNIQUE NOT NULL,
    product_name   VARCHAR(99) NOT NULL,
    category_name  VARCHAR(50) NOT NULL,          -- widened from 20, category names get truncated easily
    brand          VARCHAR(50),
    unit_price     NUMERIC(14,2) NOT NULL,        -- (comma was missing before the CONSTRAINT)
    start_date     DATE,                       -- when the product was first sold
    is_current     BOOLEAN DEFAULT TRUE,
    CONSTRAINT chk_unit_price CHECK (unit_price >= 0)
);

-- DIM_PAYMENT: how the customer paid.
-- method_name = specific method (Momo, VNPay, Visa...), method_type = group (e-wallet, card, COD).
-- The pair is unique, so the ETL does not create duplicate rows.
CREATE TABLE IF NOT EXISTS mart.Dim_Payment (
    payment_sk   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    method_name  VARCHAR(20) NOT NULL,
    method_type  VARCHAR(20),

    CONSTRAINT uq_payment UNIQUE (method_name, method_type)
);

-- DIM_STATUS: order lifecycle status.
-- is_completed drives the main business rule: only completed orders count as revenue,
-- retention and RFM. It replaces filters like WHERE status = 'completed'
-- with WHERE s.is_completed.
CREATE TABLE IF NOT EXISTS mart.Dim_Status (
    status_sk     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    status_name   VARCHAR(50) NOT NULL UNIQUE,    -- 'completed', 'cancelled', 'pending', 'returned'...
    is_completed  BOOLEAN NOT NULL                -- no DEFAULT TRUE: a wrong default would count cancelled orders as revenue
);

-- FACT_SALES: measures at order-line grain.
-- Money rule: gross_amount = quantity * unit_price
--             net_amount   = gross_amount - discount_amount
CREATE TABLE IF NOT EXISTS mart.fact_sales (
  sale_key SERIAL PRIMARY KEY,
  order_id VARCHAR(12) NOT NULL,  -- degenerate dimension
  date_key INTEGER NOT NULL REFERENCES mart.dim_date(date_key),
  customer_key INTEGER REFERENCES mart.dim_customer(customer_sk),
  product_key INTEGER REFERENCES mart.dim_product(product_sk),
  payment_method_key INTEGER REFERENCES mart.dim_payment(payment_sk),
  order_status_key INTEGER REFERENCES mart.dim_status(status_sk),
  quantity INTEGER NOT NULL CHECK (quantity > 0),
  unit_price NUMERIC(12,2) NOT NULL,
  revenue NUMERIC(12,2) NOT NULL,
  discount NUMERIC(12,2) DEFAULT 0,
  created_at TIMESTAMP DEFAULT NOW()
);


-- Indexes on FKs for join and filter performance
CREATE INDEX ix_fact_sales_date     ON mart.Fact_Sales (date_key);
CREATE INDEX ix_fact_sales_customer ON mart.Fact_Sales (customer_sk);
CREATE INDEX ix_fact_sales_product  ON mart.Fact_Sales (product_sk);
CREATE INDEX ix_fact_sales_status   ON mart.Fact_Sales (status_sk);




-- Load Date Dimension
INSERT INTO mart.dim_date (date_key, full_date, day_of_week, day_name, month, month_name, quarter, year, week_of_year)
SELECT 
  EXTRACT(YEAR FROM d)::INT * 10000 + EXTRACT(MONTH FROM d)::INT * 100 + EXTRACT(DAY FROM d)::INT as date_key,
  d,
  EXTRACT(DOW FROM d),
  TO_CHAR(d, 'Day'),
  EXTRACT(MONTH FROM d),
  TO_CHAR(d, 'Month'),
  EXTRACT(QUARTER FROM d),
  EXTRACT(YEAR FROM d),
  EXTRACT(WEEK FROM d)
FROM generate_series('2024-01-01'::DATE, '2028-12-31'::DATE, '1 day'::INTERVAL) d;

-- Load Customer Dimension
INSERT INTO mart.dim_customer (customer_id, customer_name, email, province, start_date)
SELECT customer_id, full_name, email, city, CURRENT_DATE
FROM core.customers;

-- Load Product Dimension
INSERT INTO mart.dim_product (product_id, product_name, category_name, unit_price, start_date)
SELECT p.product_id, p.product_name, c.category_name, p.unit_price, CURRENT_DATE
FROM core.products p LEFT JOIN core.categories c ON p.category_id = c.category_id
ON CONFLICT (product_id) DO NOTHING;

-- Load payment and status dimensions
INSERT INTO mart.dim_payment (method_name)
SELECT DISTINCT payment_method FROM core.payments WHERE payment_method IS NOT NULL
ON CONFLICT (method_name) DO NOTHING;

INSERT INTO mart.dim_status (status_name)
SELECT DISTINCT status FROM core.orders WHERE status IS NOT NULL
ON CONFLICT (status_name) DO NOTHING;

-- Load Fact Sales
INSERT INTO fact_sales (order_id, date_key, customer_key, product_key, payment_method_key, order_status_key, quantity, unit_price, revenue, discount)
SELECT
  o.order_id,
  EXTRACT(YEAR FROM o.order_date)::INT * 10000 + EXTRACT(MONTH FROM o.order_date)::INT * 100 + EXTRACT(DAY FROM o.order_date)::INT as date_key,
  dc.customer_key,
  dp.product_key,
  dpm.payment_method_key,
  dos.order_status_key,
  oi.quantity,
  oi.unit_price,
  oi.quantity * oi.unit_price as revenue,
  oi.discount_amount as discount
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id
JOIN dim_customer dc ON o.customer_id = dc.customer_id AND dc.is_current = TRUE
JOIN dim_product dp ON oi.product_id = dp.product_id AND dp.is_current = TRUE
LEFT JOIN payments pay ON pay.order_id = o.order_id
LEFT JOIN dim_payment_method dpm ON dpm.payment_method = pay.payment_method
LEFT JOIN dim_order_status dos ON dos.order_status = o.status;
