"""Download Nifty 50 (^NSEI) 5-minute candles from Yahoo Finance.

Source: Yahoo Finance via the unofficial `yfinance` package (free, no API key).
Yahoo only serves 5-minute history for roughly the last 60 days, so this script
requests the maximum window and keeps only regular session candles (09:15-15:29 IST).

Output: ../assets/data/nifty50_5m.json
  [{"t": "2026-10-03T09:15:00+05:30", "o": 0.0, "h": 0.0, "l": 0.0, "c": 0.0}, ...]

Usage:
  pip install yfinance pandas
  python download_nifty_5m.py
"""

import json
from pathlib import Path

import yfinance as yf

TICKER = "^NSEI"
INTERVAL = "5m"
PERIOD = "60d"  # Yahoo's maximum for 5-minute data
IST = "Asia/Kolkata"
SESSION_START = "09:15"
SESSION_LAST = "15:25"  # last 5-minute candle of the 09:15-15:30 session

OUT_PATH = Path(__file__).resolve().parent.parent / "assets" / "data" / "nifty50_5m.json"


def main() -> None:
    df = yf.download(
        TICKER,
        period=PERIOD,
        interval=INTERVAL,
        auto_adjust=False,
        progress=False,
    )
    if df.empty:
        raise SystemExit("No data returned from Yahoo Finance.")

    # yfinance can return a MultiIndex column header (Price, Ticker); flatten it.
    if hasattr(df.columns, "levels"):
        df.columns = [c[0] if isinstance(c, tuple) else c for c in df.columns]

    df = df.reset_index()
    ts_col = df.columns[0]
    df[ts_col] = df[ts_col].dt.tz_convert(IST) if df[ts_col].dt.tz is not None else df[ts_col].dt.tz_localize(IST)

    hhmm = df[ts_col].dt.strftime("%H:%M")
    df = df[(hhmm >= SESSION_START) & (hhmm <= SESSION_LAST)]
    df = df.dropna(subset=["Open", "High", "Low", "Close"])
    df = df.sort_values(ts_col)

    candles = [
        {
            "t": row[ts_col].isoformat(),
            "o": round(float(row["Open"]), 2),
            "h": round(float(row["High"]), 2),
            "l": round(float(row["Low"]), 2),
            "c": round(float(row["Close"]), 2),
        }
        for _, row in df.iterrows()
    ]

    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text(json.dumps(candles, separators=(",", ":")), encoding="utf-8")

    days = {c["t"][:10] for c in candles}
    print(f"Wrote {len(candles)} candles across {len(days)} trading days to {OUT_PATH}")


if __name__ == "__main__":
    main()
