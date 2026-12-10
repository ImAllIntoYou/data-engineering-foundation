-- Lab 1: tự hoàn thiện DDL theo business requirements và data contract.
-- Viết CREATE SCHEMA core, CREATE TABLE cho 6 entity, PK/FK/CHECK/UNIQUE,
-- index, và các câu SELECT kiểm chứng. Không nạp seed data ở Lab 1.

CREATE SCHEMA IF NOT EXISTS core;

CREATE TABLE categories (
	category_id     CHAR(6) PRIMARY KEY,
	category_name   VARCHAR(255) UNIQUE 
);

CREATE TABLE customers (
	customer_id     CHAR(9) PRIMARY KEY,
	email           VARCHAR(255) NOT NULL UNIQUE,
	status          VARCHAR(20) 
		CHECK (status IN ('active', 'inactive')),
	segment         VARCHAR(50),
	source_system   VARCHAR(255),
	ingested_at     TIMESTAMPTZ, 
	created_at      TIMESTAMPTZ NOT NULL, 
	updated_at      TIMESTAMPTZ
);

CREATE TABLE products (
	product_id      CHAR(9),
	category_id     CHAR(6),
	status          VARCHAR(20)
		CHECK (status IN ('active', 'inactive', 'discontinued')),
	unique_price    NUMERIC(14,2) CHECK (unique_price >= 0),
	cost_price      NUMERIC(14,2) CHECK (cost_price >= 0),
	source_system   VARCHAR(255),
	ingested_at     TIMESTAMPTZ, 
	created_at      TIMESTAMPTZ NOT NULL, 
	updated_at      TIMESTAMPTZ,
	PRIMARY KEY (product_id),
	FOREIGN KEY (category_id) REFERENCES categories(category_id)
);

CREATE TABLE orders (
	order_id        CHAR(9),
	customer_id     CHAR(9),
    order_date      TIMESTAMPTZ,
	status          VARCHAR(20)
		CHECK (status IN ('pending', 'confirmed', 'shipped', 'completed', 'cancelled')),
	source_system   VARCHAR(255),
	ingested_at     TIMESTAMPTZ, 
	created_at      TIMESTAMPTZ NOT NULL, 
	updated_at      TIMESTAMPTZ,
	PRIMARY KEY (order_id),
	FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE order_items (
	order_item_id   CHAR(11),
	order_id        CHAR(9) NOT NULL,
	product_id      CHAR(9) NOT NULL,
	quantity        INT CHECK (quantity > 0),
	unit_price      NUMERIC(14,2), 
    discount        NUMERIC(14,2) 
        CHECK (discount >= 0 AND discount <= unit_price * quantity),
	source_system   VARCHAR(255),
	ingested_at     TIMESTAMPTZ, 
	created_at      TIMESTAMPTZ NOT NULL, 
	updated_at      TIMESTAMPTZ,
	PRIMARY KEY (order_item_id),
	FOREIGN KEY (order_id) REFERENCES orders(order_id),
	FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE payments (
	payment_id      CHAR(9),
	order_id        CHAR(9) NOT NULL,
	amount          NUMERIC(14,2) NOT NULL,
	status          VARCHAR(20)
		CHECK (status IN ('pending', 'success', 'failed', 'refunded')),
	payment_date    DATE CHECK (payment_date >= order_date),
	order_date      DATE,
	payment_method  VARCHAR(20)
		CHECK (payment_method IN ('cash', 'bank_transfer', 'card', 'e_wallet')),
	channel         VARCHAR(20)
		CHECK (channel IN ('web', 'mobile_app', 'social')),
	source_system   VARCHAR(255),
	ingested_at     TIMESTAMPTZ, 
	created_at      TIMESTAMPTZ NOT NULL, 
	updated_at      TIMESTAMPTZ,
	PRIMARY KEY (payment_id),
	FOREIGN KEY (order_id) REFERENCES orders(order_id)
);
-- TODO: indexes and verification queries
