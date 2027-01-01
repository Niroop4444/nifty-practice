"""Shared building blocks for the market data download scripts.

Both the Bitcoin (Binance) and Nifty 50 (Yahoo Finance) downloaders fetch a
response, turn it into candles and write the same JSON file. This module holds
that common part so each script only describes its own source.

Run the scripts from this folder or from anywhere; imports resolve because the
scripts sit next to this file.
"""

from __future__ import annotations

import json
import urllib.request
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Generic, Sequence, TypeVar

T = TypeVar("T")

IST = timezone(timedelta(hours=5, minutes=30))
DATA_DIR = Path(__file__).resolve().parent.parent / "assets" / "data"


@dataclass(frozen=True)
class Result(Generic[T]):
    """Either a value or an error message. Use instead of raising for expected failures."""

    value: T | None = None
    error: str | None = None

    @classmethod
    def success(cls, value: T) -> "Result[T]":
        return cls(value=value)

    @classmethod
    def failure(cls, error: str) -> "Result[T]":
        return cls(error=error)

    @property
    def ok(self) -> bool:
        return self.error is None

    def unwrap(self) -> T:
        """Return the value, or stop the script with the error message."""
        if self.error is not None or self.value is None:
            raise SystemExit(self.error or "No value returned.")
        return self.value


@dataclass(frozen=True)
class Candle:
    """One OHLC candle in index or coin points. `time` is timezone-aware (IST)."""

    time: datetime
    open: float
    high: float
    low: float
    close: float

    def to_json(self) -> dict[str, Any]:
        """The shape the app reads: {"t", "o", "h", "l", "c"}."""
        return {
            "t": self.time.isoformat(),
            "o": round(self.open, 2),
            "h": round(self.high, 2),
            "l": round(self.low, 2),
            "c": round(self.close, 2),
        }


def get_json(urls: Sequence[str], timeout: float = 30) -> Result[Any]:
    """GET each URL in turn and return the first JSON response that succeeds."""
    errors: list[str] = []
    for url in urls:
        try:
            with urllib.request.urlopen(url, timeout=timeout) as resp:
                return Result.success(json.loads(resp.read().decode("utf-8")))
        except Exception as err:  # try the next URL
            errors.append(f"{url}: {err}")
    return Result.failure("; ".join(errors))


def save_candles(candles: list[Candle], out_path: Path) -> None:
    """Write candles as compact JSON and print a short summary."""
    out_path.parent.mkdir(parents=True, exist_ok=True)
    payload = [c.to_json() for c in candles]
    out_path.write_text(json.dumps(payload, separators=(",", ":")), encoding="utf-8")

    days = {c.time.date().isoformat() for c in candles}
    print(f"Wrote {len(candles)} candles across {len(days)} days to {out_path}")
