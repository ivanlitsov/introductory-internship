import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:introductory_internship/learning_state.dart';
import 'package:introductory_internship/lesson_page.dart';
import 'package:introductory_internship/main.dart';
import 'package:introductory_internship/vocabulary.dart';

void main() {
  test(
    'lesson contains exactly the selected vocabulary and unique choices',
    () {
      final lesson = buildLesson([topics[1], topics[3]], random: Random(1));
      expect(lesson.map((q) => q.topic.id).toSet(), {'travel', 'city'});
      expect(lesson.length, 16);
      expect(lesson.map((q) => q.entry.english).toSet(), hasLength(16));
      for (final question in lesson) {
        expect(question.options.toSet(), hasLength(4));
        expect(question.options, contains(question.entry.russian));
      }
    },
  );

  test('snapshot round-trips and excludes unknown catalogue entries', () {
    final state = const LearningState(
      selectedTopics: {'travel', 'removed'},
      theme: ThemeMode.dark,
    ).copyWith(lesson: (correct: 2, total: 8, knownWords: {'ticket', 'delay'}));
    final restored = LearningState.decode(state.encode());
    expect(restored.selectedTopics, {'travel'});
    expect(restored.knownWords, {'ticket', 'delay'});
    expect(restored.theme, ThemeMode.dark);
    expect((restored.lessons, restored.answers, restored.correct), (1, 8, 2));
    expect(LearningState.decode('{').selectedTopics, isEmpty);
    expect(restored.copyWith(clearProgress: true).selectedTopics, {'travel'});
  });

  testWidgets('selected topic drives lesson and stats update on completion', (
    tester,
  ) async {
    LearningState? saved;
    await tester.pumpWidget(
      LexiconApp(
        initial: const LearningState(),
        save: (data) async {
          saved = data;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.tap(find.text('Выбрать темы'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Путешествия'));
    await tester.pumpAndSettle();
    expect(saved?.selectedTopics, {'travel'});
    await tester.tap(find.text('Обучение'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Начать обучение'));
    await tester.pumpAndSettle();

    final questions = tester
        .widget<LessonPage>(find.byType(LessonPage))
        .questions;
    expect(questions, hasLength(8));
    for (var i = 0; i < questions.length; i++) {
      final question = questions[i];
      expect(question.topic.id, 'travel');
      expect(find.text(question.entry.english), findsOneWidget);
      final answer = i == 0
          ? question.options.firstWhere(
              (option) => option != question.entry.russian,
            )
          : question.entry.russian;
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
      expect(
        find.text(
          i == 0 ? 'Верный перевод — ${question.entry.russian}' : 'Правильно',
        ),
        findsOneWidget,
      );
      expect(saved?.lessons, 0);
      final next = find.text(i == questions.length - 1 ? 'Завершить' : 'Далее');
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pumpAndSettle();
    }

    expect(find.text('7 из 8'), findsOneWidget);
    expect((saved?.lessons, saved?.correct, saved?.answers), (1, 7, 8));
    await tester.tap(find.text('К обучению'));
    await tester.pumpAndSettle();
    expect(find.text('7 из 48'), findsOneWidget);
    expect(find.text('88%'), findsOneWidget);
  });

  testWidgets(
    'abandoned lesson does not save progress and reset keeps settings',
    (tester) async {
      LearningState? saved;
      await tester.pumpWidget(
        LexiconApp(
          initial: const LearningState(
            selectedTopics: {'city'},
            knownWords: {'bridge'},
            lessons: 1,
            correct: 1,
            answers: 8,
          ),
          save: (state) async => saved = state,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Начать обучение'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(saved, isNull);

      await tester.tap(find.text('Настройки'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Тёмное'));
      await tester.pumpAndSettle();
      expect(saved?.theme, ThemeMode.dark);
      await tester.tap(find.text('Сбросить статистику'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(saved?.lessons, 1);
      await tester.tap(find.text('Сбросить статистику'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сбросить'));
      await tester.pumpAndSettle();
      expect(saved?.lessons, 0);
      expect(saved?.selectedTopics, {'city'});
      expect(saved?.theme, ThemeMode.dark);
    },
  );
}
