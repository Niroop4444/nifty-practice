/// Shared user-facing text. Change wording here, not in the screens.
abstract final class Strings {
  // App and navigation
  static const String appTitle = 'Practice Trading';
  static const String startTrading = 'Start trading';
  static const String previousPerformances = 'Previous performances';
  static const String aiAnalysis = 'AI analysis';
  static const String reset = 'Reset';
  static const String play = 'Play';
  static const String pause = 'Pause';

  // Markets
  static const String marketNifty = 'Nifty 50';
  static const String marketBitcoin = 'Bitcoin';
  static const String niftyDisclaimer =
      'Practice on past Nifty 50 data. Not live trading. Not financial advice.';
  static const String bitcoinDisclaimer =
      'Practice on past Bitcoin (BTCUSDT) data. Not live trading. Not financial advice.';

  // Reset and delete dialogs
  static const String resetPrompt = 'What should be reset?';
  static const String restartSession = 'Restart current session';
  static const String restartStats = 'Restart stats from zero';
  static const String deleteAll = 'Delete all history';
  static const String deleteAllTitle = 'Delete all saved days?';
  static const String deleteAllBody =
      'Every saved practice day and its stats will be deleted. This cannot be undone.';
  static const String delete = 'Delete';
  static const String resetDone = 'Reset done.';

  // Common actions
  static const String cancel = 'Cancel';
  static const String place = 'Place';
  static const String placeOrder = 'Place order';
  static const String exit = 'Exit';
  static const String analyseLatest = 'Analyse my latest day';

  // Trade panel
  static const String openPosition = 'Open position';
  static const String noOpenPosition = 'No open position.';
  static const String closedTrades = 'Closed trades';
  static const String noneYet = 'None yet.';
  static const String noTradesDay = 'No trades on this day.';
  static const String noDays = 'No practice days saved yet.';
  static const String whyTrade = 'Why did you take this trade?';
  static const String dayFinished = 'Day finished.';
  static const String positionOpenHint =
      'Position open. Exit closes at the latest candle close.';
  static const String orderQueued =
      'Order queued. It fills at the next candle open.';
  static const String fillsNext = 'Fills at the next candle open.';
  static const String practiceNotStarted = 'Practice has not started.';

  // Order panel
  static const String buy = 'Buy';
  static const String sell = 'Sell';
  static const String callLeg = 'CE';
  static const String putLeg = 'PE';
  static const String lots = 'Lots';
  static const String stopLabel = 'Stop (pts, optional)';
  static const String targetLabel = 'Target (pts, optional)';
  static const String lotsInvalid = 'Lots must be a whole number, 1 or more.';
  static const String stopTargetInvalid =
      'Stop and target must be positive numbers of points, or left blank.';
  static const String reasonHint = 'e.g. Bounce off PDL with rising 9 EMA';

  // Chart labels
  static const String chartToday = 'Today';
  static const String chartPdh = 'PDH';
  static const String chartPdl = 'PDL';
  static const String chartPdc = 'PDC';
  static const String chartEntry = 'Entry';
  static const String chartStop = 'SL';
  static const String chartTarget = 'TGT';

  // History
  static const String practiceDays = 'Practice days';
  static const String daysPractised = 'Days practised';
  static const String trades = 'Trades';
  static const String winRate = 'Win rate';
  static const String totalPoints = 'Total points';
  static const String averageWin = 'Average win';
  static const String averageLoss = 'Average loss';
  static const String bestTrade = 'Best trade';
  static const String worstTrade = 'Worst trade';

  // Replay controls and filters
  static const String step = 'Step';
  static const String speed1x = '1x';
  static const String speed2x = '2x';
  static const String speed5x = '5x';
  static const String all = 'All';

  // AI analysis
  static const String analysisFailed = 'Analysis failed. ';
  static const String analysisNotSetUp =
      'AI analysis is not set up in this build yet. It needs a Firebase project and the analysis function deployed.';
  static const String analysisNeedsTrade =
      'Practise a day with at least one trade, then come back.';
  static const String analysisNoResult = 'No analysis came back. Try again.';
  static const String limitReached =
      "You've reached today's limit. Try again tomorrow.";
  static const String signInNeeded = 'Sign-in is needed first.';
  static const String detailsPrefix = 'Details: ';
}
