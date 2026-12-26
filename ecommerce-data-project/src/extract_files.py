from pathlib import Path
import json

import pandas as pd


def read_dataset(path: Path) -> pd.DataFrame:
    """Đọc file CSV hoặc JSON và trả về DataFrame."""
    path = Path(path)
    if not path.is_file():
        raise FileNotFoundError(f"Missing file: {path}")

    suffix = path.suffix.lower()
    if suffix == ".csv":
        try:
            # utf-8-sig đọc được UTF-8 có hoặc không có BOM
            df = pd.read_csv(path, encoding="utf-8-sig")
        except pd.errors.EmptyDataError as exc:
            raise ValueError(f"Empty dataset: {path}") from exc
    elif suffix == ".json":
        payload = json.loads(path.read_text(encoding="utf-8-sig"))
        if isinstance(payload, dict):
            payload = payload.get("data")
        if not isinstance(payload, list) or not all(isinstance(r, dict) for r in payload):
            raise ValueError(f"Unsupported JSON structure: {path}")
        df = pd.DataFrame(payload)
    else:
        raise ValueError(f"Unsupported file: {path}")

    if len(df) == 0:
        raise ValueError(f"Empty dataset: {path}")
    return df


def profile(df: pd.DataFrame) -> dict:
    """Số dòng, tên cột, giá trị thiếu theo cột và số dòng trùng lặp."""
    return {
        'rows': len(df),
        'columns': list(df.columns),
        'missing': df.isna().sum().to_dict(),
        'duplicates': int(df.duplicated().sum()),
    }

