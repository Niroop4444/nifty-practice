import 'package:cloud_functions/cloud_functions.dart' hide Result;
import 'package:nifty_practice/core/strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/result.dart';
import '../../data/practice_record.dart';

/// Asks for a written review of one practice day.
abstract class PracticeAnalyzer {
  Future<Result<String>> analyze(PracticeRecord record);
}

/// Sends the day to the `analyzePractice` Cloud Function. The function holds the
/// Claude API key, so none is stored in the app.
class CloudPracticeAnalyzer implements PracticeAnalyzer {
  CloudPracticeAnalyzer(this._functions);

  final FirebaseFunctions _functions;

  @override
  Future<Result<String>> analyze(PracticeRecord record) async {
    try {
      final callable = _functions.httpsCallable(
        'analyzePractice',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 70)),
      );
      final response = await callable.call<Map<String, dynamic>>(
        analysisPayload(record),
      );
      final analysis = response.data['analysis'];
      if (analysis is! String || analysis.isEmpty) {
        return const Failure(Strings.analysisNoResult);
      }
      return Success(analysis);
    } catch (e) {
      // Keep the error text: the screen maps known codes to friendly messages.
      return Failure(e.toString());
    }
  }
}

/// The part of a practice day the review needs: the market, no timestamps and no candles.
Map<String, dynamic> analysisPayload(PracticeRecord record) {
  final json = record.toJson();
  return {
    'date': json['date'],
    'completed': json['completed'],
    'market': json['market'],
    'trades': json['trades'],
  };
}

/// Null when Firebase is not set up in this build. The screen then says so.
final practiceAnalyzerProvider = Provider<PracticeAnalyzer?>((ref) => null);
