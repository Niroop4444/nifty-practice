import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'data/practice_store.dart';
import 'firebase_options.dart';
import 'features/analysis/practice_analyzer.dart';
import 'features/home/home_screen.dart';

/// Region of the analysis Cloud Function (see functions/src/index.ts).
const _functionsRegion = 'asia-south1';

/// Public site key for App Check on web. Pass it at build time, for example:
/// flutter run -d chrome --dart-define=APP_CHECK_WEB_SITE_KEY=your_key
/// It is not a secret, but keeping it out of source keeps keys per environment.
const _webAppCheckSiteKey = String.fromEnvironment('APP_CHECK_WEB_SITE_KEY');

Future<PracticeAnalyzer?> _setUpAnalyzer() async {
  // Null only when Firebase itself cannot start (no config for this platform).
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {
    return null;
  }

  // The analysis function needs a signed-in user. Anonymous sign-in gives one
  // without asking for an account. Failures are logged, not hidden.
  try {
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance.signInAnonymously();
    }
  } catch (e) {
    debugPrint('Anonymous sign-in did not work: $e');
  }

  // App Check failures should not hide the screen as "not set up". Log them so
  // the cause is visible in the console.
  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerWeb: _webAppCheckSiteKey.isEmpty
          ? null
          : ReCaptchaEnterpriseProvider(_webAppCheckSiteKey),
    );
  } catch (e) {
    debugPrint('App Check did not start: $e');
  }

  final functions = FirebaseFunctions.instanceFor(region: _functionsRegion);
  return CloudPracticeAnalyzer(functions);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final box = await Hive.openBox<String>('practice_days');
  final analyzer = await _setUpAnalyzer();

  runApp(
    ProviderScope(
      overrides: [
        practiceStoreProvider.overrideWithValue(PracticeStore(box)),
        practiceAnalyzerProvider.overrideWithValue(analyzer),
      ],
      child: const NiftyPracticeApp(),
    ),
  );
}

class NiftyPracticeApp extends StatelessWidget {
  const NiftyPracticeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nifty Practice',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}
