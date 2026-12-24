import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/external_links.dart';
import '../../domain/assistant_chat.dart';
import '../cubit/medicine_assistant_cubit.dart';

/// Chat with the medicine assistant, which answers only from trusted
/// medicine documents and shows which ones.
class MedicineAssistantPage extends StatefulWidget {
  const MedicineAssistantPage({super.key});

  @override
  State<MedicineAssistantPage> createState() => _MedicineAssistantPageState();
}

class _MedicineAssistantPageState extends State<MedicineAssistantPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  static const _examples = [
    'What are the side effects of amlodipine?',
    'What is BMI and what do the numbers mean?',
    'What do my blood pressure numbers mean?',
    'Can I take ibuprofen with losartan?',
    'How much water should I drink a day?',
    'Why am I not getting reminders?',
  ];

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? text]) {
    final question = (text ?? _input.text).trim();
    if (question.length < 2) return;
    _input.clear();
    context.read<MedicineAssistantCubit>().ask(question);
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Health assistant'.tr,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          BlocBuilder<MedicineAssistantCubit, MedicineAssistantState>(
            builder: (context, state) => state.messages.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'New chat'.tr,
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: state.sending
                        ? null
                        : context.read<MedicineAssistantCubit>().clear,
                  ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const _DisclaimerBanner(),
            Expanded(
              child: BlocConsumer<MedicineAssistantCubit, MedicineAssistantState>(
                listenWhen: (a, b) =>
                    a.messages.length != b.messages.length || a.error != b.error,
                listener: (context, state) => _scrollToEnd(),
                builder: (context, state) {
                  if (state.messages.isEmpty && !state.sending) {
                    return _EmptyChat(
                      examples: _examples,
                      onPick: (q) => _send(q.tr),
                      error: state.error,
                    );
                  }
                  return ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    children: [
                      for (final m in state.messages)
                        m.isUser ? _UserBubble(m.text) : _AnswerBubble(m),
                      if (state.sending) const _Thinking(),
                      if (state.error != null) _ErrorNote(state.error!),
                    ],
                  );
                },
              ),
            ),
            _InputBar(controller: _input, onSend: _send),
          ],
        ),
      ),
    );
  }
}

/// Always visible above the chat.
class _DisclaimerBanner extends StatelessWidget {
  const _DisclaimerBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      color: AppColors.warning.withValues(alpha: 0.12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded,
              size: 18, color: AppColors.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Not medical advice. Answers come only from trusted health '
                      'documents. Always follow your doctor or pharmacist. In an '
                      'emergency, call 102 or go to the nearest hospital.'
                  .tr,
              style: TextStyle(
                  fontSize: 12.5, height: 1.35, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  final List<String> examples;
  final ValueChanged<String> onPick;
  final String? error;
  const _EmptyChat(
      {required this.examples, required this.onPick, this.error});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(Icons.smart_toy_rounded, size: 56, color: AppColors.primary),
        const SizedBox(height: 12),
        Text(
          'Hi! How can I help?'.tr,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary),
        ),
        const SizedBox(height: 6),
        Text(
          'Ask about your medicines, health terms like BMI or blood '
                  'pressure, or how to use MediSathi. You can write in '
                  'English or Nepali.'
              .tr,
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary, height: 1.35),
        ),
        const SizedBox(height: 20),
        for (final q in examples)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              onPressed: () => onPick(q),
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                side: BorderSide(color: AppColors.tertiary, width: 1.2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(q.tr,
                  style: TextStyle(color: AppColors.textPrimary)),
            ),
          ),
        if (error != null) _ErrorNote(error!),
      ],
    );
  }
}

class _UserBubble extends StatelessWidget {
  final String text;
  const _UserBubble(this.text);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10, left: 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: Text(text,
            style: const TextStyle(color: Colors.white, height: 1.35)),
      ),
    );
  }
}

class _AnswerBubble extends StatelessWidget {
  final ChatMessage message;
  const _AnswerBubble(this.message);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10, right: 32),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.tertiary, width: 1.2),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(message.text,
                style: TextStyle(color: AppColors.textPrimary, height: 1.4)),
            if (message.sources.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Sources'.tr,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              for (final s in message.sources) _SourceRow(s),
            ] else if (message.notCovered) ...[
              const SizedBox(height: 8),
              Text(
                'Not found in the trusted documents. Please ask a pharmacist '
                        'or doctor.'
                    .tr,
                style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  final AssistantSource source;
  const _SourceRow(this.source);

  @override
  Widget build(BuildContext context) {
    final label = [
      '[${source.number}] ${source.title}',
      if (source.section != null) source.section!,
      source.publisher,
    ].join(' · ');
    return InkWell(
      onTap: source.isLink ? () => ExternalLinks.web(source.source) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: source.isLink
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  )),
            ),
            if (source.isLink)
              Icon(Icons.open_in_new_rounded,
                  size: 14, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}

class _Thinking extends StatelessWidget {
  const _Thinking();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Text('Searching…'.tr,
              style: TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  final String message;
  const _ErrorNote(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.error, size: 20),
          const SizedBox(width: 8),
          Expanded(
              child: Text(message,
                  style: TextStyle(color: AppColors.textPrimary))),
          TextButton(
            onPressed: context.read<MedicineAssistantCubit>().retry,
            child: Text('Try again'.tr),
          ),
        ],
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  const _InputBar({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    final sending =
        context.select((MedicineAssistantCubit c) => c.state.sending);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.tertiary)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              maxLength: 1000,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: 'Type your question'.tr,
                counterText: '',
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton.filled(
            tooltip: 'Send'.tr,
            onPressed: sending ? null : onSend,
            icon: const Icon(Icons.send_rounded),
          ),
        ],
      ),
    );
  }
}
