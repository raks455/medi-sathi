import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisathi/core/error/failures.dart';
import 'package:medisathi/features/medicine_assistant/domain/assistant_chat.dart';
import 'package:medisathi/features/medicine_assistant/presentation/cubit/medicine_assistant_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockRepository extends Mock implements MedicineAssistantRepository {}

void main() {
  late MockRepository repository;
  const reply = AssistantReply(
    answer: 'It can cause swollen ankles [1].',
    answeredFromDocuments: true,
    sources: [
      AssistantSource(
          number: 1, title: 'Amlodipine', publisher: 'NHS', source: 'https://x'),
    ],
  );

  setUp(() => repository = MockRepository());

  void answerWith(Either<Failure, AssistantReply> result) {
    when(() => repository.ask(
          question: any(named: 'question'),
          history: any(named: 'history'),
          language: any(named: 'language'),
        )).thenAnswer((_) async => result);
  }

  blocTest<MedicineAssistantCubit, MedicineAssistantState>(
    'shows the question, then the answer, and sends the language',
    setUp: () => answerWith(const Right(reply)),
    build: () => MedicineAssistantCubit(repository, language: () => 'ne'),
    act: (c) => c.ask('  Side effects of amlodipine?  '),
    expect: () => [
      const MedicineAssistantState(
        messages: [ChatMessage.user('Side effects of amlodipine?')],
        sending: true,
      ),
      MedicineAssistantState(messages: [
        const ChatMessage.user('Side effects of amlodipine?'),
        ChatMessage.assistant(reply),
      ]),
    ],
    verify: (_) => verify(() => repository.ask(
          question: 'Side effects of amlodipine?',
          history: const [],
          language: 'ne',
        )).called(1),
  );

  blocTest<MedicineAssistantCubit, MedicineAssistantState>(
    'a failed question is taken out of the chat and can be retried',
    setUp: () => answerWith(const Left(NetworkFailure('No internet'))),
    build: () => MedicineAssistantCubit(repository, language: () => 'en'),
    act: (c) => c.ask('Hello?'),
    skip: 1,
    expect: () => [
      const MedicineAssistantState(
          error: 'No internet', failedQuestion: 'Hello?'),
    ],
  );

  blocTest<MedicineAssistantCubit, MedicineAssistantState>(
    'earlier messages are sent as history',
    setUp: () => answerWith(const Right(reply)),
    build: () => MedicineAssistantCubit(repository, language: () => 'en'),
    act: (c) async {
      await c.ask('First?');
      await c.ask('And for children?');
    },
    verify: (_) => verify(() => repository.ask(
          question: 'And for children?',
          history: [const ChatMessage.user('First?'), ChatMessage.assistant(reply)],
          language: 'en',
        )).called(1),
  );
}
