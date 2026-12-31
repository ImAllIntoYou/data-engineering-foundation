import os
import sys
from functools import lru_cache
from pathlib import Path

import pandas as pd
from sqlalchemy import create_engine
from sqlalchemy.exc import SQLAlchemyError

from src.validators.schema_validator import load_dataset

sys.stdout.reconfigure(encoding='utf-8')
sys.stderr.reconfigure(encoding='utf-8')

DATA_DIR = Path(__file__).resolve().parents[2] / 'data' / 'dirty' / 'day_2026-07-02'

# child table: [(foreign key, parent table, error code)]
# The parent's key column has the same name as the foreign key.
FOREIGN_KEYS = {
    'products': [('category_id', 'categories', 'FK_CATEGORY_NOT_FOUND')],
    'orders': [('customer_id', 'customers', 'FK_CUSTOMER_NOT_FOUND')],
    'order_items': [
        ('order_id', 'orders', 'FK_ORDER_NOT_FOUND'),
        ('product_id', 'products', 'FK_PRODUCT_NOT_FOUND'),
    ],
    'payments': [('order_id', 'orders', 'FK_ORDER_NOT_FOUND')],
}

# Columns to read from each parent table in schema core
CORE_QUERIES = {
    'categories': 'SELECT category_id::text AS category_id FROM core.categories',
    'customers': 'SELECT customer_id::text AS customer_id FROM core.customers',
    'products': 'SELECT product_id::text AS product_id FROM core.products',
    'orders': 'SELECT order_id::text AS order_id, order_date FROM core.orders',
}

# True: a parent that arrives in the same daily batch (and passes) also counts.
# False: check against schema core only.
INCLUDE_BATCH = True

ID_COLS = {
    'products': 'product_id',
    'orders': 'order_id',
    'order_items': 'order_item_id',
    'payments': 'payment_id',
}


def clean_key(series):
    """Compare keys as trimmed text; empty values become NA."""
    return series.astype('string').str.strip().replace('', pd.NA)


def parse_dates(series):
    return pd.to_datetime(series, errors='coerce', format='ISO8601', utc=True)


@lru_cache(maxsize=1)
def get_engine():
    url = os.getenv('DATABASE_URL')
    if not url:
        raise RuntimeError('Set DATABASE_URL, e.g. postgresql+psycopg2://user:password@localhost:5432/dbname')
    return create_engine(url)


def load_core_table(table):
    return pd.read_sql(CORE_QUERIES[table], get_engine())


def split_cross_table_invalid(name, df, tables=None):
    """Return (valid_df, rejected_df); rejected_df has an extra error_code column.

    tables: optional {table name: DataFrame} of parents; read from schema core if absent.
    """
    tables = {} if tables is None else tables

    def parent(table):
        if table not in tables:
            tables[table] = load_core_table(table)
        return tables[table]

    errors = pd.Series('', index=df.index, dtype=object)

    def flag(mask, code):
        errors.loc[mask] = errors.loc[mask].map(lambda old: f'{old}|{code}' if old else code)

    # 1. Foreign keys (empty keys are left to the completeness check)
    for col, parent_name, code in FOREIGN_KEYS.get(name, []):
        keys = clean_key(df[col])
        known = clean_key(parent(parent_name)[col]).dropna()
        flag(keys.notna() & ~keys.isin(known), code)

    # 2. Chronology
    if name == 'payments':
        orders = parent('orders')
        order_dates = parse_dates(orders['order_date']).groupby(clean_key(orders['order_id'])).min()
        matched = pd.to_datetime(clean_key(df['order_id']).map(order_dates.to_dict()), utc=True)
        flag(parse_dates(df['payment_date']) < matched, 'PAYMENT_BEFORE_ORDER')

    rejected = errors != ''
    valid_df = df.loc[~rejected].copy()
    rejected_df = df.loc[rejected].copy()
    rejected_df['error_code'] = errors.loc[rejected]
    return valid_df, rejected_df


def describe(name, row, code):
    prefix = f'{name} id={row[ID_COLS[name]]}'
    if code == 'PAYMENT_BEFORE_ORDER':
        return f"{prefix} order_id={row['order_id']} payment_date={row['payment_date']} ({code})"
    col = next(c for c, _, error in FOREIGN_KEYS[name] if error == code)
    return f'{prefix} {col}={row[col]} NOT FOUND ({code})'


def add_batch_rows(tables, table, batch_df):
    """Make parents from today's batch visible to the child checks."""
    if table not in tables:
        tables[table] = load_core_table(table)
    cols = tables[table].columns
    tables[table] = pd.concat([tables[table], batch_df[cols]], ignore_index=True)


def main():
    tables = {}

    if INCLUDE_BATCH:
        # categories and customers have no foreign keys to check
        for name in ('categories', 'customers'):
            try:
                add_batch_rows(tables, name, load_dataset(DATA_DIR, name))
            except FileNotFoundError:
                pass  # no batch file: use core only

    # Order matters: products and orders are parents of the later tables
    for name in FOREIGN_KEYS:
        try:
            df = load_dataset(DATA_DIR, name)
            valid_df, rejected_df = split_cross_table_invalid(name, df, tables)
            if INCLUDE_BATCH and name in CORE_QUERIES:
                add_batch_rows(tables, name, valid_df)
        except (FileNotFoundError, ValueError, KeyError, SQLAlchemyError) as e:
            print(f'[{name}] ERROR: {e}')
            continue

        print(f'\n=== {name}: {len(df)} rows, {len(valid_df)} valid, {len(rejected_df)} rejected ===')
        for _, row in rejected_df.iterrows():
            for code in row['error_code'].split('|'):
                print(describe(name, row, code))


if __name__ == '__main__':
    main()