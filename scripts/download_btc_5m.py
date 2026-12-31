"""Download Bitcoin (BTCUSDT) 5-minute candles from Binance's public API.

Source: Binance public market data (no API key needed).
Binance serves up to 1000 candles per request, so this script pages back
about 60 days and writes every 5-minute candle, all day, in IST.

Output: ../assets/data/btc_5m.json
  [{"t": "2026-10-03T00:00:00+05:30", "o": 0.0, "h": 0.0, "l": 0.0, "c": 0.0}, ...]

Usage (standard library only, no install needed):
  python download_btc_5m.py
"""

import json
import urllib.request
from datetime import datetime, timedelta, timezone
from pathlib import Path

HOSTS = ["https://api.binance.com", "https://data-api.binance.vision"]
SYMBOL = "BTCUSDT"
INTERVAL = "5m"
DAYS = 60
LIMIT = 1000
IST = timezone(timedelta(hours=5, minutes=30))
STEP_MS = 5 * 60 * 1000

OUT_PATH = Path(__file__).resolve().parent.parent / "assets" / "data" / "btc_5m.json"


def fetch(start_ms: int, end_ms: int) -> list:
    last_error = None
    for host in HOSTS:
        url = (
            f"{host}/api/v3/klines?symbol={SYMBOL}&interval={INTERVAL}"
            f"&startTime={start_ms}&endTime={end_ms}&limit={LIMIT}"
        )
        try:
            with urllib.request.urlopen(url, timeout=30) as resp:
                return json.loads(resp.read().decode("utf-8"))
        except Exception as err:  # try the next host
            last_error = err
    raise SystemExit(f"Binance request failed: {last_error}")


def main() -> None:
    now = datetime.now(IST).replace(second=0, microsecond=0)
    # Whole IST days only: from midnight, DAYS days ago, up to the last full candle.
    end_day = now.replace(hour=0, minute=0)
    start_day = end_day - timedelta(days=DAYS)
    start_ms = int(start_day.timestamp() * 1000)
    end_ms = int(end_day.timestamp() * 1000) - 1

    rows: dict[int, list] = {}
    cursor = start_ms
    while cursor < end_ms:
        batch = fetch(cursor, end_ms)
        if not batch:
            break
        for row in batch:
            rows[int(row[0])] = row
        cursor = int(batch[-1][0]) + STEP_MS

    candles = []
    for open_ms in sorted(rows):
        row = rows[open_ms]
        when = datetime.fromtimestamp(open_ms / 1000, tz=IST)
        candles.append(
            {
                "t": when.isoformat(),
                "o": round(float(row[1]), 2),
                "h": round(float(row[2]), 2),
                "l": round(float(row[3]), 2),
                "c": round(float(row[4]), 2),
            }
        )

    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(json.dumps(candles, separators=(",", ":")), encoding="utf-8")

    days = {c["t"][:10] for c in candles}
    print(f"Wrote {len(candles)} candles across {len(days)} days to {OUT_PATH}")


if __name__ == "__main__":
    main()
