import 'package:flutter/material.dart';

import '../core/constants.dart';

/// The practice-only banner shown on every practice screen.
class PracticeDisclaimer extends StatelessWidget {
  const PracticeDisclaimer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.amber.shade100,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(kPracticeDisclaimer, style: TextStyle(fontSize: 12)),
    );
  }
}
