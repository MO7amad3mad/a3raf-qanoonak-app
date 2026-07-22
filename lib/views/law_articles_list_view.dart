import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../layouts/main_layout.dart';
import '../models/law_article.dart';
import '../models/law_document.dart';
import 'article_detail_view.dart';

/// قائمة المواد لقانون واحد بتصميم بطاقات.
class LawArticlesListView extends StatelessWidget {
  const LawArticlesListView({super.key, required this.document});

  final LawDocument document;

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            document.lawNameAr,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: ListView.builder(
          padding: const EdgeInsets.only(top: 8, bottom: 24),
          itemCount: document.articles.length,
          itemBuilder: (context, index) {
            final LawArticle article = document.articles[index];
            return _ArticleCard(
              lawNameAr: document.lawNameAr,
              lawKey: document.lawKey,
              article: article,
            );
          },
        ),
      ),
    );
  }
}

class _ArticleCard extends StatefulWidget {
  const _ArticleCard({
    required this.lawNameAr,
    required this.lawKey,
    required this.article,
  });

  final String lawNameAr;
  final String lawKey;
  final LawArticle article;

  @override
  State<_ArticleCard> createState() => _ArticleCardState();
}

class _ArticleCardState extends State<_ArticleCard> with SingleTickerProviderStateMixin {
  late final AnimationController _flashController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  late final Animation<double> _flashOpacity = Tween<double>(
    begin: 0,
    end: 0.24,
  ).animate(CurvedAnimation(parent: _flashController, curve: Curves.easeOutSine));

  @override
  void dispose() {
    _flashController.dispose();
    super.dispose();
  }

  Future<void> _openArticle() async {
    HapticFeedback.lightImpact();
    await _flashController.forward();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ArticleDetailView(
          lawNameAr: widget.lawNameAr,
          lawKey: widget.lawKey,
          article: widget.article,
        ),
      ),
    );
    if (!mounted) return;
    _flashController.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final article = widget.article;
    final hasDialect = article.dialectExplanation.trim().isNotEmpty;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          FadeTransition(
            opacity: _flashOpacity,
            child: Container(
              color: const Color(0xFFC5A059),
              height: 220,
            ),
          ),
          InkWell(
            onTap: _openArticle,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        child: Text(
                          article.articleNumber,
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Hero(
                          tag: 'article-title-${article.id}',
                          child: Material(
                            color: Colors.transparent,
                            child: Text(
                              article.title,
                              style: Theme.of(context).textTheme.titleSmall,
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (article.officialText.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      article.officialText,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
                      textAlign: TextAlign.right,
                    ),
                  ],
                  if (hasDialect)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Chip(
                          label: const Text('فيها شرح دارجة'),
                          visualDensity: VisualDensity.compact,
                          avatar: Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
