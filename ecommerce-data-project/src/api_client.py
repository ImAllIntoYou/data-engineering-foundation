import time
import requests
from .config import SETTINGS
from .logger import get_logger

log = get_logger('api')


def fetch_all_pages(
    resource: str,
    updated_after: str | None = None,
    page_size: int = 100,
    timeout: int = 10,
    max_retries: int = 3,
    backoff_seconds: float = 1.0,
) -> list[dict]:
    """
    Thu thập toàn bộ các trang dữ liệu từ một tài nguyên REST API với cơ chế
    Bounded Exponential Retry, kiểm soát timeout và bảo mật API key.
    """
    page = 1
    rows = []

    while True:
        params = {'page': page, 'page_size': page_size}
        if updated_after:
            params['updated_after'] = updated_after

        last_error = None
        payload = None

        # Vòng lặp retry có giới hạn (Bounded Retry)
        for attempt in range(1, max_retries + 1):
            try:
                response = requests.get(
                    f"{SETTINGS.api_url}/{resource}",
                    params=params,
                    headers={'X-API-Key': SETTINGS.api_key},
                    timeout=timeout,  # Ngăn treo network vô hạn
                )
                response.raise_for_status()  # Phát hiện lỗi 4xx/5xx
                payload = response.json()
                break  # Thành công -> thoát vòng lặp retry
            except (requests.RequestException, ValueError) as exc:
                last_error = exc
                log.warning(
                    "resource=%s page=%s attempt=%s/%s error=%s",
                    resource,
                    page,
                    attempt,
                    max_retries,
                    exc,
                )
                if attempt == max_retries:
                    # Hết lượt retry -> ném RuntimeError có ngữ cảnh rõ ràng
                    raise RuntimeError(
                        f"API failed after {max_retries} attempts: {resource} page {page}"
                    ) from exc
                
                # Exponential backoff: 1s -> 2s -> 4s
                sleep_time = backoff_seconds * (2 ** (attempt - 1))
                time.sleep(sleep_time)

        page_rows = payload.get('data', [])
        rows.extend(page_rows)
        log.info(
            "resource=%s page=%s rows=%s total_so_far=%s",
            resource,
            page,
            len(page_rows),
            len(rows),
        )

        # Điều kiện dừng phân trang: has_next là False
        if not payload.get('has_next'):
            break

        page += 1

    return rows
