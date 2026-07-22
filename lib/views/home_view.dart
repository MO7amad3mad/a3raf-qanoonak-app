import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../layouts/main_layout.dart';
import '../models/law_document.dart';
import '../providers/law_provider.dart';
import '../services/search_service.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_loading_widget.dart';
import 'about_view.dart';
import 'article_detail_view.dart';
import 'law_articles_list_view.dart';
import 'legal_chat_view.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  void _showLawSearch(BuildContext context, List<LawDocument> docs) {
    final parentNavigator = Navigator.of(context);
    showSearch<void>(
      context: context,
      delegate: LawsSearchDelegate(
        documents: docs,
        onHitSelected: (hit) {
          parentNavigator.push(
            MaterialPageRoute<void>(
              builder: (_) => ArticleDetailView(
                lawNameAr: hit.lawNameAr,
                lawKey: hit.lawKey,
                article: hit.article,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LawProvider>();
    final docs = provider.documents;

    return MainLayout(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('اعرف قانونك'),
          actions: [
            IconButton(
              tooltip: 'عن التطبيق',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AboutView(),
                  ),
                );
              },
              icon: const Icon(Icons.info_outline_rounded),
            ),
            IconButton(
              tooltip: 'مساعد قانوني',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LegalChatView(),
                  ),
                );
              },
              icon: const Icon(Icons.chat_rounded),
            ),
            if (docs != null)
              IconButton(
                tooltip: 'بحث',
                onPressed: () => _showLawSearch(context, docs),
                icon: const Icon(Icons.search_rounded),
              ),
          ],
        ),
        body: _HomeBody(provider: provider, docs: docs),
      ),
    );
  }
}

IconData _lawIconForKey(String lawKey) {
  switch (lawKey) {
    case 'labor':
      return Icons.gavel_rounded;
    case 'personal_status':
      return Icons.menu_book_rounded;
    case 'criminal_procedure':
      return Icons.balance_rounded;
    default:
      return Icons.description_outlined;
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({required this.provider, required this.docs});

  final LawProvider provider;
  final List<LawDocument>? docs;

  @override
  Widget build(BuildContext context) {
    if (provider.isLoading) {
      return const CustomLoadingWidget();
    }
    if (provider.loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'تعذّر تحميل القوانين',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                provider.loadError!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => provider.loadLaws(),
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }

    final list = docs;
    if (list == null || list.isEmpty) {
      return const Center(child: Text('لا توجد بيانات قوانين.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: list.length,
      itemBuilder: (context, i) {
        final doc = list[i];

        return Card(
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppTheme.copperGold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _lawIconForKey(doc.lawKey),
                color: AppTheme.copperGold,
              ),
            ),
            title: Text(
              doc.lawNameAr,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            subtitle: Text(
              'آخر تحديث: ${doc.lastUpdated}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            trailing: const Icon(Icons.chevron_left_rounded),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LawArticlesListView(document: doc),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// بحث عام عبر المواد؛ التطبيع العربي يتم داخل [SearchService] ([ArabicSearchNormalizer]).
class LawsSearchDelegate extends SearchDelegate<void> {
  LawsSearchDelegate({
    required this.documents,
    required this.onHitSelected,
  });

  final List<LawDocument> documents;
  final void Function(LawSearchHit hit) onHitSelected;

  List<LawSearchHit> _hitsForCurrentQuery() {
    return SearchService.searchInDocuments(
      documents: documents,
      query: query,
    );
  }

  Widget _buildHitList(BuildContext context) {
    if (query.trim().isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'اكتب للبحث في عناوين المواد والنص والكلمات المفتاحية.\n'
            'البحث يتجاهل التشكيل والهمزات حسب التطبيع العربي.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      );
    }

    final hits = _hitsForCurrentQuery();
    if (hits.isEmpty) {
      return const _SearchEmptyState();
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        itemCount: hits.length,
        itemBuilder: (context, idx) {
          final h = hits[idx];
          final a = h.article;
          return _AnimatedSearchResultCard(
            key: ValueKey('${query.trim()}-${a.id}-$idx'),
            index: idx,
            child: Card(
              elevation: 1.1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: ListTile(
                title: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: a.articleNumber,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                      const TextSpan(text: ' · '),
                      TextSpan(text: a.title),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                ),
                subtitle: Text(
                  h.lawNameAr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.right,
                ),
                onTap: () {
                  close(context, null);
                  onHitSelected(h);
                },
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  String get searchFieldLabel => 'ابحث في القوانين…';

  @override
  TextStyle? get searchFieldStyle =>
      const TextStyle(color: Color(0xFFF4E5D4), fontSize: 15);

  @override
  ThemeData appBarTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: AppTheme.darkWoodBrown,
        foregroundColor: const Color(0xFFF4E5D4),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: const Color(0xFF3A251A),
        hintStyle: const TextStyle(color: Color(0xFFBFA891)),
      ),
      textTheme: base.textTheme.apply(
        bodyColor: const Color(0xFFF4E5D4),
        displayColor: const Color(0xFFF4E5D4),
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    if (query.isEmpty) return null;
    return [
      IconButton(
        tooltip: 'مسح',
        icon: const Icon(Icons.clear_rounded),
        onPressed: () => query = '',
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      tooltip: 'إغلاق',
      icon: const Icon(Icons.arrow_back_rounded),
      onPressed: () => close(context, null),
    );
  }

  /// نتائج فورية أثناء الكتابة.
  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildHitList(context);
  }

  /// نفس المنطق عند إرسال البحث من لوحة المفاتيح.
  @override
  Widget buildResults(BuildContext context) {
    return _buildHitList(context);
  }
}

class _AnimatedSearchResultCard extends StatefulWidget {
  const _AnimatedSearchResultCard({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<_AnimatedSearchResultCard> createState() => _AnimatedSearchResultCardState();
}

class _AnimatedSearchResultCardState extends State<_AnimatedSearchResultCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  late final Animation<double> _opacity =
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
  late final Animation<Offset> _offset = Tween<Offset>(
    begin: const Offset(0, 0.12),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    final delay = Duration(milliseconds: 90 * widget.index);
    Future<void>.delayed(delay, () {
      if (mounted) _controller.forward();
    });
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

class _SearchEmptyState extends StatefulWidget {
  const _SearchEmptyState();

  @override
  State<_SearchEmptyState> createState() => _SearchEmptyStateState();
}

class _SearchEmptyStateState extends State<_SearchEmptyState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        final ring = 56 + (t * 16);
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 130,
                  height: 130,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: ring,
                        height: ring,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFFC5A059).withValues(alpha: 0.35),
                            width: 2,
                          ),
                        ),
                      ),
                      const Icon(Icons.search_rounded, size: 38, color: Color(0xFFC5A059)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'يا زول فتش بكلمة تانية',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
