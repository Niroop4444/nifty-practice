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

import yfinance as yf

from market_data import DATA_DIR, IST, Candle, Result, save_candles

TICKER = "^NSEI"
INTERVAL = "5m"
PERIOD = "60d"  # Yahoo's maximum for 5-minute data
SESSION_START = "09:15"
SESSION_LAST = "15:25"  # last 5-minute candle of the 09:15-15:30 session

OUT_PATH = DATA_DIR / "nifty50_5m.json"


def fetch_session_candles() -> Result[list[Candle]]:
    """Regular-session 5-minute candles, oldest first, in IST."""
    try:
        df = yf.download(
            TICKER,
            period=PERIOD,
            interval=INTERVAL,
            auto_adjust=False,
            progress=False,
        )
    except Exception as err:
        return Result.failure(f"Yahoo Finance request failed: {err}")

    if df.empty:
        return Result.failure("No data returned from Yahoo Finance.")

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

    return Result.success(
        [
            Candle(
                time=row[ts_col].to_pydatetime(),
                open=float(row["Open"]),
                high=float(row["High"]),
                low=float(row["Low"]),
                close=float(row["Close"]),
            )
            for _, row in df.iterrows()
        ]
    )


def main() -> None:
    save_candles(fetch_session_candles().unwrap(), OUT_PATH)


if __name__ == "__main__":
    main()
