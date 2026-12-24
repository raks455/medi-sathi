import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/dio_guard.dart';
import '../../../core/network/repository_guard.dart';
import '../domain/assistant_chat.dart';

class MedicineAssistantRemoteDataSource {
  final Dio dio;
  MedicineAssistantRemoteDataSource(this.dio);

  /// The server keeps at most this many earlier messages.
  static const maxHistory = 12;

  Future<AssistantReply> ask({
    required String question,
    required List<ChatMessage> history,
    required String language,
  }) =>
      dioGuard(() async {
        final recent = history.length > maxHistory
            ? history.sublist(history.length - maxHistory)
            : history;
        final res = await dio.post(
          ApiConstants.assistantAsk,
          data: {
            'question': question,
            'language': language,
            'history': [
              for (final m in recent)
                {'role': m.isUser ? 'user' : 'assistant', 'content': m.text},
            ],
          },
          // The assistant may search the documents several times before
          // answering; on top of Render waking up, that can take a while.
          options: Options(receiveTimeout: const Duration(seconds: 120)),
        );
        return fromJson(res.data as Map<String, dynamic>);
      });

  static AssistantReply fromJson(Map<String, dynamic> j) => AssistantReply(
        answer: j['answer'] as String,
        answeredFromDocuments: j['answered_from_documents'] as bool? ?? false,
        notCovered: j['not_covered'] as bool? ?? false,
        sources: [
          for (final s in (j['sources'] as List? ?? const []))
            AssistantSource(
              number: (s as Map<String, dynamic>)['number'] as int,
              title: s['title'] as String,
              publisher: s['publisher'] as String,
              source: s['source'] as String,
              section: s['section'] as String?,
            ),
        ],
      );
}

class MedicineAssistantRepositoryImpl implements MedicineAssistantRepository {
  final MedicineAssistantRemoteDataSource remote;
  MedicineAssistantRepositoryImpl(this.remote);

  @override
  Future<Either<Failure, AssistantReply>> ask({
    required String question,
    required List<ChatMessage> history,
    required String language,
  }) =>
      guardApiCall(() =>
          remote.ask(question: question, history: history, language: language));
}
