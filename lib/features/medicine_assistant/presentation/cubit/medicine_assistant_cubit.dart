import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/assistant_chat.dart';

class MedicineAssistantState extends Equatable {
  final List<ChatMessage> messages;

  /// True while waiting for an answer.
  final bool sending;

  /// Why the last question got no answer; it can be sent again.
  final String? error;
  final String? failedQuestion;

  const MedicineAssistantState({
    this.messages = const [],
    this.sending = false,
    this.error,
    this.failedQuestion,
  });

  @override
  List<Object?> get props => [messages, sending, error, failedQuestion];
}

/// One chat with the medicine assistant. Kept only while the screen is open:
/// questions about medicines are health information, and nothing is saved.
class MedicineAssistantCubit extends Cubit<MedicineAssistantState> {
  final MedicineAssistantRepository repository;

  /// 'en' or 'ne', read when each question is sent.
  final String Function() language;

  MedicineAssistantCubit(this.repository, {required this.language})
      : super(const MedicineAssistantState());

  Future<void> ask(String question) async {
    final text = question.trim();
    if (text.length < 2 || state.sending) return;

    final history = state.messages;
    emit(MedicineAssistantState(
      messages: [...history, ChatMessage.user(text)],
      sending: true,
    ));

    final result = await repository.ask(
      question: text,
      history: history,
      language: language(),
    );
    if (isClosed) return;
    result.fold(
      // The question is taken back out, so sending it again does not show
      // it twice or send it as history.
      (f) => emit(MedicineAssistantState(
        messages: history,
        error: f.message,
        failedQuestion: text,
      )),
      (reply) => emit(MedicineAssistantState(
        messages: [...state.messages, ChatMessage.assistant(reply)],
      )),
    );
  }

  Future<void> retry() async {
    final question = state.failedQuestion;
    if (question != null) await ask(question);
  }

  void clear() {
    if (!state.sending) emit(const MedicineAssistantState());
  }
}
