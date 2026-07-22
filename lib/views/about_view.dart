import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../layouts/main_layout.dart';
import '../theme/app_theme.dart';

class AboutView extends StatelessWidget {
  const AboutView({super.key});

  // TODO(Mohamad): Replace with final production links.
  static const String _facebookUrl = 'https://www.facebook.com/';
  static const String _channelUrl = 'https://t.me/';

  Future<void> _openUrl(BuildContext context, String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذّر فتح الرابط حالياً.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('عن التطبيق'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: const [
            _FadeInSection(
              order: 0,
              child: _AppHeaderCard(),
            ),
            _FadeInSection(
              order: 1,
              child: _DeveloperCard(),
            ),
            _FadeInSection(
              order: 2,
              child: _DisclaimerCard(),
            ),
            _FadeInSection(
              order: 3,
              child: _VersionCard(),
            ),
            _FadeInSection(
              order: 4,
              child: _Spacing(height: 8),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: _FadeInSection(
              order: 5,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _SocialButton(
                        icon: Icons.facebook_rounded,
                        label: 'فيسبوك',
                        onTap: _openFacebook,
                      ),
                      _SocialButton(
                        icon: Icons.campaign_outlined,
                        label: 'قناة التواصل',
                        onTap: _openChannel,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openFacebook(BuildContext context) => _openUrl(context, _facebookUrl);

  void _openChannel(BuildContext context) => _openUrl(context, _channelUrl);
}

class _AppHeaderCard extends StatelessWidget {
  const _AppHeaderCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.copperGold.withValues(alpha: 0.15),
                    border: Border.all(
                      color: AppTheme.copperGold.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Icon(Icons.balance_rounded),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'خبير القانون السوداني',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'شركة 249nextGen',
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.copperGold,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeveloperCard extends StatelessWidget {
  const _DeveloperCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: AppTheme.copperGold.withValues(alpha: 0.12),
          ),
          child: const Icon(Icons.person_outline_rounded),
        ),
        title: Text(
          'تطوير: محمد عماد (Mohamad Emad)',
          textAlign: TextAlign.right,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}

class _DisclaimerCard extends StatelessWidget {
  const _DisclaimerCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'هذا التطبيق مرجع تقني استرشادي، لا يغني عن استشارة المحامين المختصين أو الرجوع للجريدة الرسمية',
          textAlign: TextAlign.right,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.55),
        ),
      ),
    );
  }
}

class _VersionCard extends StatelessWidget {
  const _VersionCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'الإصدار التجريبي 1.0.0 - أبريل 2026',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppTheme.copperGold,
                fontWeight: FontWeight.w600,
              ),
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final void Function(BuildContext context) onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonalIcon(
      onPressed: () => onTap(context),
      icon: Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(
        foregroundColor: AppTheme.darkWoodBrown,
      ),
    );
  }
}

class _Spacing extends StatelessWidget {
  const _Spacing({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(height: height);
}

class _FadeInSection extends StatefulWidget {
  const _FadeInSection({
    required this.order,
    required this.child,
  });

  final int order;
  final Widget child;

  @override
  State<_FadeInSection> createState() => _FadeInSectionState();
}

class _FadeInSectionState extends State<_FadeInSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final Animation<double> _opacity =
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
  late final Animation<Offset> _offset = Tween<Offset>(
    begin: const Offset(0, 0.06),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(
      Duration(milliseconds: 90 * widget.order),
      () {
        if (mounted) _controller.forward();
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _offset,
        child: widget.child,
      ),
    );
  }
}
