import sys
from collections import Counter
from pathlib import Path

import pandas as pd

from src.validators.schema_validator import REQUIRED, load_dataset, validate_schema

sys.stdout.reconfigure(encoding='utf-8')
sys.stderr.reconfigure(encoding='utf-8')

EMAIL_REGEX = r'^[^@\s]+@[^@\s]+\.[^@\s]+$'

# Allowed values per dataset
ENUMS = {
    'customers': {'status': {'active', 'inactive'}},
    'products': {'status': {'active', 'inactive', 'discontinued'}},
    'orders': {
        'status': {'pending', 'confirmed', 'shipped', 'completed', 'cancelled'},
        'channel': {'web', 'mobile_app', 'social'},
    },
    'payments': {
        'payment_status': {'pending', 'success', 'failed', 'refunded'},
        'payment_method': {'cash', 'bank_transfer', 'card', 'e_wallet'},
    },
}

# column: (error code, True if the value must be strictly > 0)
RANGES = {
    'unit_price': ('NEGATIVE_PRICE', False),
    'quantity': ('NON_POSITIVE_QUANTITY', True),
    'order_total': ('NEGATIVE_ORDER_TOTAL', False),
    'amount': ('NEGATIVE_AMOUNT', False),
    'discount_amount': ('NEGATIVE_DISCOUNT', False),
}


def has_value(series):
    """Missing values are reported by the completeness check, not here."""
    return series.notna() & (series.astype(str).str.strip() != '')


def split_valid_invalid(name, df):
    """Return (valid_df, rejected_df); rejected_df has an extra error_code column."""
    errors = pd.Series('', index=df.index, dtype=object)

    def flag(mask, code):
        errors.loc[mask] = errors.loc[mask].map(lambda old: f'{old}|{code}' if old else code)

    # 1. Email
    if 'email' in df.columns:
        matches = df['email'].astype(str).str.fullmatch(EMAIL_REGEX)
        flag(has_value(df['email']) & ~matches, 'INVALID_EMAIL')

    # 2. Enum
    for col, allowed in ENUMS.get(name, {}).items():
        if col in df.columns:
            flag(has_value(df[col]) & ~df[col].isin(allowed), f'INVALID_{col.upper()}')

    # 3. Range
    numbers = {}
    for col, (code, strictly_positive) in RANGES.items():
        if col in df.columns:
            num = pd.to_numeric(df[col], errors='coerce')
            numbers[col] = num
            flag(has_value(df[col]) & num.isna(), f'INVALID_{col.upper()}')
            flag(num <= 0 if strictly_positive else num < 0, code)

    # 4. Consistency
    if {'discount_amount', 'quantity', 'unit_price'} <= set(df.columns):
        gross = numbers['quantity'] * numbers['unit_price']
        flag(numbers['discount_amount'] > gross, 'DISCOUNT_EXCEEDS_GROSS')

    rejected = errors != ''
    valid_df = df.loc[~rejected].copy()
    rejected_df = df.loc[rejected].copy()
    rejected_df['error_code'] = errors.loc[rejected]
    return valid_df, rejected_df


def count_violations(rejected_df):
    return Counter(code for codes in rejected_df['error_code'] for code in codes.split('|'))


def print_counts(counts):
    if not counts:
        print('No violations')
    for code, count in counts.most_common():
        print(f'{code}: {count}')


def main():
    project_root = Path(__file__).resolve().parents[2]
    data_dir = project_root / 'data' / 'dirty' / 'day_2026-07-02'
    total = Counter()

    for name in REQUIRED:
        try:
            df = load_dataset(data_dir, name)
            validate_schema(name, df)
        except (FileNotFoundError, ValueError) as e:
            print(f'[{name}] ERROR: {e}')
            continue

        valid_df, rejected_df = split_valid_invalid(name, df)
        counts = count_violations(rejected_df)
        total += counts
        print(f'\n=== {name}: {len(df)} rows, {len(valid_df)} valid, {len(rejected_df)} rejected ===')
        print_counts(counts)

    print('\n=== TOTAL violations per rule ===')
    print_counts(total)


if __name__ == '__main__':
    main()