import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';

/// A trusted document an answer cites as [number].
class AssistantSource extends Equatable {
  final int number;
  final String title;
  final String publisher;

  /// A web address or a full citation.
  final String source;
  final String? section;

  const AssistantSource({
    required this.number,
    required this.title,
    required this.publisher,
    required this.source,
    this.section,
  });

  bool get isLink => source.startsWith('http://') || source.startsWith('https://');

  @override
  List<Object?> get props => [number, title, publisher, source, section];
}

class AssistantReply extends Equatable {
  final String answer;
  final List<AssistantSource> sources;

  /// False when no trusted document covered the question.
  final bool answeredFromDocuments;

  /// A health or medicine question the documents did not cover, so the app
  /// suggests a pharmacist or doctor. False for greetings, small talk and
  /// questions about the app.
  final bool notCovered;

  const AssistantReply({
    required this.answer,
    required this.sources,
    required this.answeredFromDocuments,
    this.notCovered = false,
  });

  @override
  List<Object?> get props => [answer, sources, answeredFromDocuments, notCovered];
}

enum ChatRole { user, assistant }

class ChatMessage extends Equatable {
  final ChatRole role;
  final String text;
  final List<AssistantSource> sources;
  final bool answeredFromDocuments;
  final bool notCovered;

  const ChatMessage.user(this.text)
      : role = ChatRole.user,
        sources = const [],
        answeredFromDocuments = false,
        notCovered = false;

  ChatMessage.assistant(AssistantReply reply)
      : role = ChatRole.assistant,
        text = reply.answer,
        sources = reply.sources,
        answeredFromDocuments = reply.answeredFromDocuments,
        notCovered = reply.notCovered;

  bool get isUser => role == ChatRole.user;

  @override
  List<Object?> get props =>
      [role, text, sources, answeredFromDocuments, notCovered];
}

abstract class MedicineAssistantRepository {
  /// [history] is the chat so far, oldest first, so follow-up questions
  /// make sense. [language] is 'en' or 'ne'.
  Future<Either<Failure, AssistantReply>> ask({
    required String question,
    required List<ChatMessage> history,
    required String language,
  });
}
