import 'package:flutter/material.dart';

import '../widgets/legal_disclaimer_banner.dart';

/// هيكل أساسي: Banner ثم المحتوى ([child] عادة يكون [Scaffold] للشاشة الحالية).
class MainLayout extends StatelessWidget {
  const MainLayout({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LegalDisclaimerBanner(),
          Expanded(child: child),
        ],
      ),
    );
  }
}
