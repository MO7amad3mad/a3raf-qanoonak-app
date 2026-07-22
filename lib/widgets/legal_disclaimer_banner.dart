import 'package:flutter/material.dart';

import '../constants/constants.dart';

/// شريط إخلاء مسؤولية ثابت أعلى المحتوى الرئيسي.
class LegalDisclaimerBanner extends StatelessWidget {
  const LegalDisclaimerBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Material(
        color: cs.secondaryContainer.withValues(alpha: 0.95),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, size: 20, color: cs.secondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  kLegalDisclaimerText,
                  textAlign: TextAlign.right,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        height: 1.35,
                        color: cs.onSecondaryContainer,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
