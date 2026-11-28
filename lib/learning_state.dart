import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'vocabulary.dart';

class LearningState {
  const LearningState({
    this.selectedTopics = const {},
    this.knownWords = const {},
    this.lessons = 0,
    this.answers = 0,
    this.correct = 0,
    this.theme = ThemeMode.system,
  });

  final Set<String> selectedTopics;
  final Set<String> knownWords;
  final int lessons;
  final int answers;
  final int correct;
  final ThemeMode theme;

  LearningState copyWith({
    Set<String>? selectedTopics,
    ThemeMode? theme,
    LessonResult? lesson,
    bool clearProgress = false,
  }) {
    return LearningState(
      selectedTopics: selectedTopics ?? this.selectedTopics,
      theme: theme ?? this.theme,
      knownWords: clearProgress
          ? const {}
          : {...knownWords, ...?lesson?.knownWords},
      lessons: clearProgress ? 0 : lessons + (lesson == null ? 0 : 1),
      answers: clearProgress ? 0 : answers + (lesson?.total ?? 0),
      correct: clearProgress ? 0 : correct + (lesson?.correct ?? 0),
    );
  }

  static LearningState decode(String? raw) {
    if (raw == null) return const LearningState();
    try {
      final value = jsonDecode(raw);
      if (value is! Map<String, dynamic>) return const LearningState();
      Set<String> strings(String key) => switch (value[key]) {
        final List<Object?> items => items.whereType<String>().toSet(),
        _ => <String>{},
      };
      int count(String key) => switch (value[key]) {
        final int number when number >= 0 => number,
        _ => 0,
      };
      return LearningState(
        selectedTopics: strings(
          'topics',
        ).intersection({for (final topic in topics) topic.id}),
        knownWords: strings('known').intersection({
          for (final topic in topics)
            for (final entry in topic.entries) entry.english,
        }),
        lessons: count('lessons'),
        answers: count('answers'),
        correct: count('correct').clamp(0, count('answers')),
        theme: ThemeMode.values.asNameMap()[value['theme']] ?? ThemeMode.system,
      );
    } on FormatException {
      return const LearningState();
    }
  }

  String encode() => jsonEncode({
    'topics': selectedTopics.toList(),
    'known': knownWords.toList(),
    'lessons': lessons,
    'answers': answers,
    'correct': correct,
    'theme': theme.name,
  });
}

class LearningStore {
  LearningStore() : _preferences = SharedPreferencesAsync();

  static const _key = 'vocabulary_state_v1';
  final SharedPreferencesAsync _preferences;

  Future<LearningState> read() async =>
      LearningState.decode(await _preferences.getString(_key));

  Future<void> write(LearningState state) =>
      _preferences.setString(_key, state.encode());
}
