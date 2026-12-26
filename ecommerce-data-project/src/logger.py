import logging
from pathlib import Path

LOG_DIR = Path(__file__).resolve().parents[1] / "logs"
LOG_FILE = LOG_DIR / "pipeline.log"
LOG_FORMAT = "%(asctime)s | %(levelname)s | %(name)s | %(message)s"


def get_logger(name: str = "pipeline") -> logging.Logger:
    """Logger ghi đồng thời ra console và logs/pipeline.log."""
    LOG_DIR.mkdir(exist_ok=True)
    logger = logging.getLogger(name)
    if logger.handlers:
        return logger

    logger.setLevel(logging.INFO)
    formatter = logging.Formatter(LOG_FORMAT)
    for handler in (
        logging.FileHandler(LOG_FILE, encoding="utf-8"),
        logging.StreamHandler(),
    ):
        handler.setFormatter(formatter)
        logger.addHandler(handler)

    # Không đẩy lên root logger để tránh in trùng
    logger.propagate = False
    return logger


if __name__ == "__main__":
    log = get_logger()
    log.info("Logger ready, log file: %s", LOG_FILE)
    missing = LOG_DIR.parent / "data" / "missing.csv"
    try:
        missing.read_text(encoding="utf-8")
    except FileNotFoundError as exc:
        log.error("Read failed dataset=%s path=%s error=%s", missing.stem, missing, exc)