import 'package:flutter/material.dart';

import 'vocabulary.dart';

class LessonPage extends StatefulWidget {
  const LessonPage({super.key, required this.questions, required this.save});

  final List<Question> questions;
  final Future<bool> Function(LessonResult) save;

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  final Set<String> _known = {};
  int _index = 0;
  String? _answer;
  bool _saving = false;
  bool _finished = false;

  void _choose(Question question, String choice) {
    if (_answer != null) return;
    setState(() {
      _answer = choice;
      if (choice == question.entry.russian) {
        _known.add(question.entry.english);
      }
    });
  }

  Future<void> _advance() async {
    if (_answer == null || _saving) return;
    if (_index + 1 < widget.questions.length) {
      setState(() {
        _index++;
        _answer = null;
      });
      return;
    }

    setState(() => _saving = true);
    final saved = await widget.save((
      correct: _known.length,
      total: widget.questions.length,
      knownWords: Set.unmodifiable(_known),
    ));
    if (!mounted) return;
    setState(() {
      _saving = false;
      _finished = saved;
    });
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось сохранить результат. Повторите попытку.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.questions.length;
    final question = widget.questions[_index];
    final correct = question.entry.russian;
    final text = Theme.of(context).textTheme;

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_finished ? 'Результат' : 'Занятие'),
          automaticallyImplyLeading: !_saving,
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: _finished
                    ? [
                        Text(
                          '${_known.length} из $total',
                          style: text.displaySmall,
                        ),
                        const SizedBox(height: 8),
                        const Text('Правильных ответов'),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('К обучению'),
                        ),
                      ]
                    : [
                        Text(
                          '${question.topic.title} · ${_index + 1} из $total',
                          style: text.labelLarge,
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: (_index + (_answer == null ? 0 : 1)) / total,
                        ),
                        const SizedBox(height: 28),
                        Text('Выберите перевод', style: text.bodyMedium),
                        const SizedBox(height: 6),
                        Text(
                          question.entry.english,
                          style: text.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 20),
                        for (final choice in question.options)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: OutlinedButton(
                              onPressed: _answer == null
                                  ? () => _choose(question, choice)
                                  : null,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(50),
                                alignment: Alignment.centerLeft,
                              ),
                              child: Text(
                                _answer != null && choice == correct
                                    ? '✓  $choice'
                                    : _answer == choice
                                    ? '×  $choice'
                                    : choice,
                              ),
                            ),
                          ),
                        if (_answer != null) ...[
                          const SizedBox(height: 10),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _answer == correct
                                  ? 'Правильно'
                                  : 'Верный перевод — $correct',
                              style: text.titleMedium,
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: _saving ? null : _advance,
                            child: Text(
                              _saving
                                  ? 'Сохранение…'
                                  : _index + 1 == total
                                  ? 'Завершить'
                                  : 'Далее',
                            ),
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
