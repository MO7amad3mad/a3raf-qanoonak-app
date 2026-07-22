import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/groq_env.dart';
import '../layouts/main_layout.dart';
import '../providers/law_provider.dart';
import '../services/legal_chat_service.dart';
import '../services/search_service.dart';
import '../theme/app_theme.dart';

/// محادثة حية مع Groq؛ المرجع يُستخرج محلياً من مواد القوانين في التطبيق.
class LegalChatView extends StatefulWidget {
  const LegalChatView({super.key});

  static const String routeName = '/legal-chat';

  @override
  State<LegalChatView> createState() => _LegalChatViewState();
}

class _ChatBubble {
  _ChatBubble.user(this.text)
      : isUser = true,
        hits = const [];

  _ChatBubble.assistant(this.text, {required this.hits})
      : isUser = false;

  final bool isUser;
  final String text;
  final List<LawSearchHit> hits;
}

class _LegalChatViewState extends State<LegalChatView> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<_ChatBubble> _messages = [];
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;

    final docs = context.read<LawProvider>().documents;
    if (docs == null || docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('القوانين لسه ما اتحمّلت. جرّب بعد شوية.')),
      );
      return;
    }

    setState(() {
      _messages.add(_ChatBubble.user(text));
      _controller.clear();
      _sending = true;
    });
    _scrollToEnd();

    try {
      final prior = _messages.length <= 1
          ? <LegalChatHistoryTurn>[]
          : _messages
              .sublist(0, _messages.length - 1)
              .map(
                (b) => LegalChatHistoryTurn(
                  role: b.isUser ? 'user' : 'assistant',
                  content: b.text,
                ),
              )
              .toList(growable: false);

      final result = await LegalChatService.completeTurn(
        userMessage: text,
        documents: docs,
        conversationHistory: prior,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatBubble.assistant(
            result.assistantReply,
            hits: result.sourceHits,
          ),
        );
        _sending = false;
      });
    } on LegalChatException catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatBubble.assistant(e.message, hits: const []));
        _sending = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatBubble.assistant(
            'صار خطأ غير متوقع: $e',
            hits: const [],
          ),
        );
        _sending = false;
      });
    }
    _scrollToEnd();
  }

  @override
  Widget build(BuildContext context) {
    final groqReady = isGroqConfigured;

    return MainLayout(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مساعد قانوني'),
          actions: [
            IconButton(
              tooltip: groqReady ? 'المفتاح مُعدّ' : 'ناقص مفتاح Groq',
              onPressed: () {
                showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('الاتصال بـ Groq'),
                    content: Text(
                      groqReady
                          ? 'المفتاح موجود في البيئة وجاهز للمحادثة الحية.'
                          : 'أضف GROQ_API_KEY في ملف `.env` بجذر المشروع أو في assets/env/app.env (أو --dart-define).',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('تمام'),
                      ),
                    ],
                  ),
                );
              },
              icon: Icon(
                groqReady ? Icons.verified_outlined : Icons.key_off_outlined,
                color: groqReady ? const Color(0xFFB8E986) : null,
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            if (!groqReady)
              Material(
                color: AppTheme.copperGold.withValues(alpha: 0.18),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          size: 20, color: AppTheme.darkWoodBrown.withValues(alpha: 0.85)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'ضيف GROQ_API_KEY في ملف `.env` عشان المحادثة الحية تشتغل.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: _messages.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.support_agent_rounded,
                              size: 52,
                              color: AppTheme.copperGold.withValues(alpha: 0.85),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'اسأل عن أي موضوع قانوني: التطبيق ح يفتش محلياً في ملفات القوانين، يمرّر النصوص لـ Groq، والرد يكون بلهجة سودانية محترمة وبناءً على المواد دي بس.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                      itemCount: _messages.length + (_sending ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (_sending && i == _messages.length) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(
                              child: SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(strokeWidth: 2.5),
                              ),
                            ),
                          );
                        }
                        final m = _messages[i];
                        return _MessageTile(bubble: m);
                      },
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 5,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: 'اكتب سؤالك هنا…',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _sending ? null : _send,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.all(14),
                        shape: const CircleBorder(),
                      ),
                      child: Icon(
                        Icons.send_rounded,
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageTile extends StatelessWidget {
  const _MessageTile({required this.bubble});

  final _ChatBubble bubble;

  @override
  Widget build(BuildContext context) {
    final isUser = bubble.isUser;
    final bg = isUser
        ? AppTheme.copperGold.withValues(alpha: 0.28)
        : const Color(0xFFFFFAF4);
    final align = isUser ? Alignment.centerRight : Alignment.centerLeft;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Align(
        alignment: align,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.88,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16).copyWith(
                bottomRight: isUser ? const Radius.circular(4) : null,
                bottomLeft: !isUser ? const Radius.circular(4) : null,
              ),
              border: Border.all(
                color: const Color(0x44C78A45),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    bubble.text,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (!isUser && bubble.hits.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'مواد رُفعت للمرجع:',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: bubble.hits.map((h) {
                        final law = h.lawNameAr;
                        final shortLaw =
                            law.length <= 24 ? law : '${law.substring(0, 24)}…';
                        return Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            '$shortLaw · م.${h.article.articleNumber}',
                            style: const TextStyle(fontSize: 11),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
