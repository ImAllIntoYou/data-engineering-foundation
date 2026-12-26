"""Chạy từ thư mục gốc: python -m scripts.log_extract"""
from src.config import SETTINGS
from src.extract_files import profile, read_dataset

BATCH = SETTINGS.root / "data" / "incremental" / "day_2026-07-01"
FILES = [
    "customers_daily.csv",
    "products_daily.csv",
    "orders_daily.csv",
    "order_items_daily.csv",
    "payments_daily.json",
]
ERROR_CASES = [BATCH / "missing.csv", SETTINGS.root / "requirements.txt"]


def main() -> None:
    lines = []
    for path in [BATCH / name for name in FILES] + ERROR_CASES:
        try:
            info = profile(read_dataset(path))
            lines.append(
                f"[SUCCESS] {path.name}: {info['rows']} rows, "
                f"{info['columns']} columns, {info['duplicate_rows']} duplicates"
            )
        except (FileNotFoundError, ValueError) as exc:
            lines.append(f"[ERROR] {path.name} -> {type(exc).__name__}: {exc}")

    out = SETTINGS.root / "docs" / "evidence" / "05-extract.txt"
    out.parent.mkdir(parents=True, exist_ok=True)
    text = "\n".join(lines)
    out.write_text(text + "\n", encoding="utf-8")
    print(text)


if __name__ == "__main__":
    main()