"""Download Bitcoin (BTCUSDT) 5-minute candles from Binance's public API.

Source: Binance public market data (no API key needed).
Binance serves up to 1000 candles per request, so this script pages back
about 60 days and writes every 5-minute candle, all day, in IST.

Output: ../assets/data/btc_5m.json
  [{"t": "2026-10-03T00:00:00+05:30", "o": 0.0, "h": 0.0, "l": 0.0, "c": 0.0}, ...]

Usage (standard library only, no install needed):
  python download_btc_5m.py
"""

from datetime import datetime, timedelta

from market_data import DATA_DIR, IST, Candle, Result, get_json, save_candles

HOSTS = ["https://api.binance.com", "https://data-api.binance.vision"]
SYMBOL = "BTCUSDT"
INTERVAL = "5m"
DAYS = 60
LIMIT = 1000
STEP_MS = 5 * 60 * 1000

OUT_PATH = DATA_DIR / "btc_5m.json"


def fetch_klines(start_ms: int, end_ms: int) -> Result[list]:
    """One page of raw Binance klines. Each row: [openTime, open, high, low, close, ...]."""
    urls = [
        f"{host}/api/v3/klines?symbol={SYMBOL}&interval={INTERVAL}"
        f"&startTime={start_ms}&endTime={end_ms}&limit={LIMIT}"
        for host in HOSTS
    ]
    return get_json(urls)


def to_candle(row: list) -> Candle:
    return Candle(
        time=datetime.fromtimestamp(int(row[0]) / 1000, tz=IST),
        open=float(row[1]),
        high=float(row[2]),
        low=float(row[3]),
        close=float(row[4]),
    )


def fetch_all_candles() -> Result[list[Candle]]:
    """Pages back DAYS days. Whole IST days only, up to the last full candle."""
    now = datetime.now(IST).replace(second=0, microsecond=0)
    end_day = now.replace(hour=0, minute=0)
    start_day = end_day - timedelta(days=DAYS)
    start_ms = int(start_day.timestamp() * 1000)
    end_ms = int(end_day.timestamp() * 1000) - 1

    rows: dict[int, list] = {}
    cursor = start_ms
    while cursor < end_ms:
        page = fetch_klines(cursor, end_ms)
        if not page.ok:
            return Result.failure(f"Binance request failed: {page.error}")
        batch = page.unwrap()
        if not batch:
            break
        for row in batch:
            rows[int(row[0])] = row
        cursor = int(batch[-1][0]) + STEP_MS

    return Result.success([to_candle(rows[t]) for t in sorted(rows)])


def main() -> None:
    save_candles(fetch_all_candles().unwrap(), OUT_PATH)


if __name__ == "__main__":
    main()
