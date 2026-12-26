"""Chạy từ thư mục gốc: python -m scripts.log_profiling"""
from src.extract_files import profile, read_dataset
from src.config import SETTINGS
from scripts.log_extract import BATCH, FILES


def main() -> None:
    lines = []
    for name in FILES:
        path = BATCH / name
        info = profile(read_dataset(path))
        lines.append(
            f"dataset={path.stem} rows={info['rows']} cols={len(info['columns'])} "
            f"missing={info['missing']} duplicates={info['duplicates']}"
        )

    out = SETTINGS.root / "docs" / "evidence" / "05-profiling.txt"
    out.parent.mkdir(parents=True, exist_ok=True)
    text = "\n".join(lines)
    out.write_text(text + "\n", encoding="utf-8")
    print(text)


if __name__ == "__main__":
    main()