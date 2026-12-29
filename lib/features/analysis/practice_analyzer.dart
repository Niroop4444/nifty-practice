import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/practice_record.dart';

/// Asks for a written review of one practice day.
abstract class PracticeAnalyzer {
  Future<String> analyze(PracticeRecord record);
}

/// Sends the day to the `analyzePractice` Cloud Function. The function holds the
/// Claude API key, so none is stored in the app.
class CloudPracticeAnalyzer implements PracticeAnalyzer {
  CloudPracticeAnalyzer(this._functions);

  final FirebaseFunctions _functions;

  @override
  Future<String> analyze(PracticeRecord record) async {
    final callable = _functions.httpsCallable(
      'analyzePractice',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 70)),
    );
    final result = await callable.call<Map<String, dynamic>>(
      analysisPayload(record),
    );
    final analysis = result.data['analysis'];
    if (analysis is! String || analysis.isEmpty) {
      throw StateError('No analysis came back. Try again.');
    }
    return analysis;
  }
}

/// The part of a practice day the review needs: no timestamps and no candles.
Map<String, dynamic> analysisPayload(PracticeRecord record) {
  final json = record.toJson();
  return {
    'date': json['date'],
    'completed': json['completed'],
    'trades': json['trades'],
  };
}

/// Null when Firebase is not set up in this build. The screen then says so.
final practiceAnalyzerProvider = Provider<PracticeAnalyzer?>((ref) => null);
