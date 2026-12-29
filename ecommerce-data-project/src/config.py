from dataclasses import dataclass, field
from pathlib import Path
import os

from dotenv import load_dotenv

ROOT = Path(__file__).resolve().parents[1]

# Chỉ định rõ file .env ở thư mục gốc của project
load_dotenv(ROOT / ".env")


def _env(name: str, default: str):
    """Field đọc biến môi trường tại thời điểm khởi tạo Settings."""
    return field(default_factory=lambda: os.getenv(name, default))


@dataclass(frozen=True)
class Settings:
    root: Path = ROOT

    database_url: str = _env(
        "DATABASE_URL",
        "postgresql+psycopg://de_user:de_password@localhost:5433/ecommerce",
    )
    api_url: str = _env("MOCK_API_URL", "http://localhost:8000")
    api_key: str = _env("MOCK_API_KEY", "training-key")

    # Đường dẫn suy ra từ root, không truyền vào constructor
    raw_dir: Path = field(init=False)
    staging_dir: Path = field(init=False)
    reject_dir: Path = field(init=False)
    metadata_dir: Path = field(init=False)
    report_dir: Path = field(init=False)

    def __post_init__(self) -> None:
        paths = {
            "raw_dir": self.root / "data" / "raw",
            "staging_dir": self.root / "data" / "staging",
            "reject_dir": self.root / "data" / "reject",
            "metadata_dir": self.root / "metadata",
            "report_dir": self.root / "reports",
        }
        # frozen=True chặn gán thông thường nên phải dùng object.__setattr__
        for name, path in paths.items():
            object.__setattr__(self, name, path)


SETTINGS = Settings()