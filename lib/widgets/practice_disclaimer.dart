import 'package:flutter/material.dart';
import 'package:nifty_practice/core/tokens.dart';

import '../core/constants.dart';
import '../core/spacing.dart';

/// The practice-only banner shown on every practice screen.
/// Pass [text] to show a different notice in the same box.
class PracticeDisclaimer extends StatelessWidget {
  const PracticeDisclaimer({super.key, this.text = kPracticeDisclaimer});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: Colors.amber.shade100,
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
      child: Text(text, style: const TextStyle(fontSize: TextSize.sm)),
    );
  }
}
