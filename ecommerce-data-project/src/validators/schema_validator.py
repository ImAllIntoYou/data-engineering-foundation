import json
import sys
from pathlib import Path

import pandas as pd

# Windows mặc định dùng cp1252 khi ghi ra file, không in được tiếng Việt
sys.stdout.reconfigure(encoding='utf-8')
sys.stderr.reconfigure(encoding='utf-8')

REQUIRED = {
    'customers': ['customer_id', 'full_name', 'email', 'status'],
    'products': ['product_id', 'category_id', 'product_name', 'unit_price', 'status'],
    'orders': ['order_id', 'customer_id', 'order_date', 'status', 'order_total'],
    'order_items': ['order_item_id', 'order_id', 'product_id', 'quantity', 'unit_price', 'discount_amount'],
    'payments': ['payment_id', 'order_id', 'payment_date', 'payment_status', 'amount'],
}

# Giả định: mọi cột trong contract đều bắt buộc có giá trị.
# Nếu đề bài có REQUIRED_VALUES riêng thì thay vào đây.
REQUIRED_VALUES = {name: list(cols) for name, cols in REQUIRED.items()}

NUMERIC_COLS = {'unit_price', 'order_total', 'quantity', 'discount_amount', 'amount'}
DATE_COLS = {'order_date', 'payment_date'}


def validate_schema(name, df):
    if name not in REQUIRED:
        raise ValueError(f"[{name}] Dataset không có trong Data Contract")
    missing = [c for c in REQUIRED[name] if c not in df.columns]
    if missing:
        raise ValueError(f"[{name}] SCHEMA MISMATCH: thiếu cột bắt buộc {missing}")
    return True


def read_json_file(path):
    """Đọc JSON dạng mảng, JSON Lines, hoặc {"key": [...]}."""
    text = path.read_text(encoding='utf-8-sig')
    try:
        data = json.loads(text)
    except json.JSONDecodeError:
        data = [json.loads(line) for line in text.splitlines() if line.strip()]

    if isinstance(data, dict):
        lists = [v for v in data.values() if isinstance(v, list)]
        data = lists[0] if len(lists) == 1 else [data]

    return pd.DataFrame(data, dtype=object)


def load_dataset(data_dir, name):
    csv_path = data_dir / f'{name}_daily.csv'
    json_path = data_dir / f'{name}_daily.json'
    if csv_path.exists():
        return pd.read_csv(csv_path, dtype=str)
    if json_path.exists():
        return read_json_file(json_path)
    raise FileNotFoundError(f'Không tìm thấy {name}_daily.csv hoặc .json trong {data_dir}')


def missing_mask(df, cols):
    """True nếu ô là NULL, chuỗi rỗng hoặc chỉ có khoảng trắng."""
    return df[cols].apply(lambda s: s.isna() | (s.astype(str).str.strip() == ''))


def score_rows(name, df):
    cols = REQUIRED_VALUES[name]
    missing = missing_mask(df, cols)
    valid = ~missing

    # Sai kiểu cũng tính là không hợp lệ
    for col in cols:
        if col in NUMERIC_COLS:
            valid[col] &= pd.to_numeric(df[col], errors='coerce').notna()
        elif col in DATE_COLS:
            valid[col] &= pd.to_datetime(df[col], errors='coerce', format='ISO8601').notna()

    result = df.copy()
    result['missing_fields'] = missing.apply(
        lambda r: ', '.join(c for c in cols if r[c]), axis=1)
    result['invalid_fields'] = (~valid & ~missing).apply(
        lambda r: ', '.join(c for c in cols if r[c]), axis=1)
    result['quality_score'] = (valid.sum(axis=1) / len(cols) * 100).round(2)
    return result, missing.sum()


def main():
    # src/validators/schema_validator.py -> lùi 2 cấp là thư mục gốc project
    project_root = Path(__file__).resolve().parents[2]
    data_dir = project_root / 'data' / 'dirty' / 'day_2026-07-02'

    print('Đang đọc từ:', data_dir)
    print('Các file có trong đó:', [p.name for p in data_dir.glob('*')])

    for name in REQUIRED:
        try:
            df = load_dataset(data_dir, name)
            validate_schema(name, df)
        except (FileNotFoundError, ValueError) as e:
            print(f'[{name}] LỖI: {e}')
            continue

        result, missing_count = score_rows(name, df)
        bad_rows = result[result['quality_score'] < 100]
        print(f'\n=== {name}: {len(result)} dòng ===')
        print('Số ô thiếu theo cột:', missing_count[missing_count > 0].to_dict())
        print('Điểm trung bình:', round(result['quality_score'].mean(), 2))
        print('Số dòng dưới 100 điểm:', len(bad_rows))
        if not bad_rows.empty:
            print(bad_rows.head().to_string())


if __name__ == '__main__':
    main()