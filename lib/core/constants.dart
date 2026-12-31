/// Lot size used to convert index points to rupees. Default is 75; the user can change it later.
const int kLotSize = 75;

/// EMA periods shown on the chart.
const int kFastEmaPeriod = 9;
const int kSlowEmaPeriod = 21;

/// Number of previous sessions drawn to the left of today.
const int kPreviousSessions = 2;

/// Number of candle slots shown on the chart at once.
const int kChartWindow = 120;

/// Replay pace: milliseconds per candle for each speed.
const Map<int, int> kReplayMsPerCandle = {1: 5000, 2: 3000, 5: 1000};

/// Bundled candle data.
const String kCandleAsset = 'assets/data/nifty50_5m.json';

/// Bitcoin candle data (Binance BTCUSDT, 5-minute, IST days of 288 candles).
const String kBtcCandleAsset = 'assets/data/btc_5m.json';

/// Shown on every practice screen.
const String kPracticeDisclaimer =
    'Practice on past Nifty 50 data. Not live trading. Not financial advice.';
