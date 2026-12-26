from pathlib import Path
import sys

import pandas as pd

LOWER_COLS = ("email", "status", "payment_status", "payment_method", "channel")
NUMERIC_COLS = (
    "unit_price", "cost_price", "order_total",
    "discount_amount", "amount", "quantity",
)


def _strip(value):
    return value.strip() if isinstance(value, str) else value


def _lower(value):
    return value.lower() if isinstance(value, str) else value


def normalize(df: pd.DataFrame) -> pd.DataFrame:
    """Chuẩn hóa kỹ thuật trên bản sao, không thay đổi DataFrame đầu vào."""
    out = df.copy()
    out.columns = [str(c).strip().lower() for c in out.columns]

    for col in out.columns:
        # pandas 3 dùng dtype "str" cho chuỗi, nên kiểm tra cả hai
        if pd.api.types.is_object_dtype(out[col]) or pd.api.types.is_string_dtype(out[col]):
            out[col] = out[col].map(_strip, na_action="ignore")

    for col in LOWER_COLS:
        if col in out.columns:
            out[col] = out[col].map(_lower, na_action="ignore")

    for col in NUMERIC_COLS:
        if col in out.columns:
            out[col] = pd.to_numeric(out[col], errors="coerce")

    for col in out.columns:
        if col.endswith(("_at", "_date")):
            # format="mixed": không biến giá trị hợp lệ thành NaT chỉ vì khác định dạng
            out[col] = pd.to_datetime(out[col], errors="coerce", utc=True, format="mixed")

    return out


def main() -> None:
    # Cho phép chạy trực tiếp: python src\transform.py
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
    from src.config import SETTINGS
    from src.extract_files import read_dataset

    batch = SETTINGS.root / "data" / "incremental" / "day_2026-07-01"
    names = [
        "customers_daily.csv", "products_daily.csv", "orders_daily.csv",
        "order_items_daily.csv", "payments_daily.json",
    ]

    blocks = []
    for name in names:
        raw = read_dataset(batch / name)
        clean = normalize(raw)
        blocks.append(
            f"===== {name} =====\n"
            f"--- BEFORE ---\n{raw.head(5).to_string()}\n"
            f"--- AFTER ---\n{clean.head(5).to_string()}\n"
            f"--- DTYPES AFTER ---\n{clean.dtypes.to_string()}\n"
        )

    out = SETTINGS.root / "docs" / "evidence" / "05-normalize.txt"
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text("\n".join(blocks), encoding="utf-8")
    print(f"Saved: {out}")


if __name__ == "__main__":
    main()