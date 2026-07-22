import 'package:flutter/material.dart';

import '../layouts/main_layout.dart';
import '../models/law_article.dart';
import 'lawyers_map_view.dart';

/// تفاصيل مادة مع تبديل لإظهار شرح الدارجة عند وجوده.
class ArticleDetailView extends StatefulWidget {
  const ArticleDetailView({
    super.key,
    required this.lawNameAr,
    required this.lawKey,
    required this.article,
  });

  final String lawNameAr;
  final String lawKey;
  final LawArticle article;

  @override
  State<ArticleDetailView> createState() => _ArticleDetailViewState();
}

class _ArticleDetailViewState extends State<ArticleDetailView> {
  late bool _showDialect;

  @override
  void initState() {
    super.initState();
    _showDialect = false;
  }

  String _specializationForLawKey(String lawKey) {
    switch (lawKey) {
      case 'labor':
        return 'قضايا العمل';
      case 'personal_status':
        return 'الأحوال الشخصية';
      case 'criminal_procedure':
        return 'الإجراءات الجنائية';
      default:
        return 'قانون عام';
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasDialect = widget.article.dialectExplanation.trim().isNotEmpty;

    return MainLayout(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'مادة ${widget.article.articleNumber}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.lawNameAr,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.secondary,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Hero(
              tag: 'article-title-${widget.article.id}',
              child: Material(
                color: Colors.transparent,
                child: Text(
                  widget.article.title,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.right,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'النص الرسمي',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            SelectableText(
              widget.article.officialText,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(height: 1.55),
              textAlign: TextAlign.right,
            ),
            if (hasDialect) ...[
              const Divider(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'شرح الدارجة',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  Switch(
                    value: _showDialect,
                    onChanged: (v) => setState(() => _showDialect = v),
                  ),
                ],
              ),
              if (_showDialect) ...[
                const SizedBox(height: 8),
                SelectableText(
                  widget.article.dialectExplanation,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(height: 1.55),
                  textAlign: TextAlign.right,
                ),
              ],
            ],
            if (widget.article.keywords.isNotEmpty) ...[
              const Divider(height: 32),
              Text(
                'كلمات مفتاحية',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.end,
                children: widget.article.keywords
                    .map((k) => Chip(label: Text(k)))
                    .toList(growable: false),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                final specialization = _specializationForLawKey(widget.lawKey);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LawyersMapView(
                      initialSpecialization: specialization,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.balance_rounded),
              label: const Text('استشر محامي متخصص'),
            ),
          ],
        ),
      ),
    );
  }
}
