import json
from collections import Counter
from pathlib import Path

import pandas as pd

from src.validators import integrity_validator as integrity
from src.validators.business_validator import count_violations, split_valid_invalid
from src.validators.schema_validator import load_dataset, score_rows, validate_schema

PROJECT_ROOT = Path(__file__).resolve().parents[1]
REPORT_DIR = PROJECT_ROOT / 'reports'

# Parents come before children
DATASETS = ['customers', 'products', 'orders', 'order_items', 'payments']


def check_dataset(name, df, tables):
    """Run completeness -> business rules -> integrity. Each bad row is rejected once."""
    errors = Counter()
    by_stage = {'schema': 0, 'completeness': 0, 'business': 0, 'integrity': 0}

    try:
        validate_schema(name, df)
    except ValueError as e:
        print(e)
        by_stage['schema'] = len(df)
        return df.iloc[0:0], df, by_stage, errors

    scored, _ = score_rows(name, df)
    complete = scored['quality_score'] == 100
    valid_df = df.loc[complete]
    rejected = [df.loc[~complete]]
    by_stage['completeness'] = len(rejected[0])

    valid_df, bad = split_valid_invalid(name, valid_df)
    rejected.append(bad)
    by_stage['business'] = len(bad)
    errors += count_violations(bad)

    if name in integrity.FOREIGN_KEYS:
        valid_df, bad = integrity.split_cross_table_invalid(name, valid_df, tables)
        rejected.append(bad)
        by_stage['integrity'] = len(bad)
        errors += count_violations(bad)

    return valid_df, pd.concat(rejected), by_stage, errors


def main():
    tables = {}
    if integrity.INCLUDE_BATCH:
        try:
            categories = load_dataset(integrity.DATA_DIR, 'categories')
            integrity.add_batch_rows(tables, 'categories', categories)
        except FileNotFoundError:
            pass  # use core.categories only

    rows, details = [], {}
    for name in DATASETS:
        df = load_dataset(integrity.DATA_DIR, name)
        valid_df, rejected_df, by_stage, errors = check_dataset(name, df, tables)

        n_input, n_valid, n_rejected = len(df), len(valid_df), len(rejected_df)
        assert n_input == n_valid + n_rejected, (
            f'{name}: invariant broken, {n_input} != {n_valid} + {n_rejected}')
        print(f'{name}: {n_input} = {n_valid} + {n_rejected} OK')

        rows.append({'dataset': name, 'input': n_input, 'valid': n_valid, 'rejected': n_rejected})
        details[name] = {**rows[-1], 'rejected_by_stage': by_stage, 'errors': dict(errors)}

        if integrity.INCLUDE_BATCH and name in integrity.CORE_QUERIES:
            integrity.add_batch_rows(tables, name, valid_df)

    report = pd.DataFrame(rows)
    summary = {
        'batch': integrity.DATA_DIR.name,
        'totals': {k: int(report[k].sum()) for k in ('input', 'valid', 'rejected')},
        'datasets': details,
    }

    REPORT_DIR.mkdir(exist_ok=True)
    report.to_csv(REPORT_DIR / 'data_quality_report.csv', index=False)
    (REPORT_DIR / 'data_quality_summary.json').write_text(
        json.dumps(summary, indent=2, ensure_ascii=False), encoding='utf-8')


if __name__ == '__main__':
    main()