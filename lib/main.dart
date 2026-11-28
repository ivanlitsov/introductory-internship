import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'learning_state.dart';
import 'lesson_page.dart';
import 'vocabulary.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = LearningStore();
  LearningState initial;
  try {
    initial = await store.read();
  } on Exception {
    initial = const LearningState();
  }
  runApp(LexiconApp(initial: initial, save: store.write));
}

class LexiconApp extends StatefulWidget {
  const LexiconApp({super.key, required this.initial, required this.save});

  final LearningState initial;
  final Future<void> Function(LearningState) save;

  @override
  State<LexiconApp> createState() => _LexiconAppState();
}

class _LexiconAppState extends State<LexiconApp> {
  late LearningState _data = widget.initial;
  bool _saving = false;

  Future<bool> _save(LearningState next) async {
    if (_saving) return false;
    setState(() => _saving = true);
    try {
      await widget.save(next);
      if (mounted) setState(() => _data = next);
      return true;
    } on Exception {
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  ThemeData _theme(Brightness brightness) {
    final colors = ColorScheme.fromSeed(
      seedColor: Colors.black,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
    );
    return ThemeData(
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surface,
      dividerColor: colors.outlineVariant,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.surface,
        indicatorColor: colors.surfaceContainerHighest,
        height: 68,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Лексика',
    debugShowCheckedModeBanner: false,
    locale: const Locale('ru'),
    supportedLocales: const [Locale('ru')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    themeMode: _data.theme,
    home: _Home(data: _data, busy: _saving, save: _save),
  );
}

class _Home extends StatefulWidget {
  const _Home({required this.data, required this.busy, required this.save});

  final LearningState data;
  final bool busy;
  final Future<bool> Function(LearningState) save;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  int _tab = 0;
  bool _lessonOpen = false;

  static const _titles = ['Обучение', 'Словарь', 'Настройки'];

  Future<void> _save(LearningState next) async {
    final saved = await widget.save(next);
    if (!saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить изменения.')),
      );
    }
  }

  Future<void> _start(List<Topic> selected) async {
    if (_lessonOpen || widget.busy || selected.isEmpty) return;
    _lessonOpen = true;
    final questions = buildLesson(selected);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => LessonPage(
            questions: questions,
            save: (result) => widget.save(widget.data.copyWith(lesson: result)),
          ),
        ),
      );
    } finally {
      _lessonOpen = false;
    }
  }

  Future<void> _reset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Сбросить статистику?'),
        content: const Text(
          'Результаты всех завершённых занятий будут удалены.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Сбросить'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _save(widget.data.copyWith(clearProgress: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final selected = topics
        .where((topic) => data.selectedTopics.contains(topic.id))
        .toList();
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              key: PageStorageKey(_tab),
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              children: [
                Text(
                  _titles[_tab],
                  style: text.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 24),
                if (_tab == 0) ...[
                  _Statistics(data: data),
                  const SizedBox(height: 28),
                  Text('Темы занятия', style: text.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    selected.isEmpty
                        ? 'Выберите темы в словаре, чтобы начать.'
                        : selected.map((topic) => topic.title).join(' · '),
                    style: text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (selected.isEmpty)
                    OutlinedButton(
                      onPressed: () => setState(() => _tab = 1),
                      child: const Text('Выбрать темы'),
                    ),
                  FilledButton(
                    onPressed: selected.isEmpty || widget.busy
                        ? null
                        : () => _start(selected),
                    child: const Text('Начать обучение'),
                  ),
                ] else if (_tab == 1) ...[
                  Text(
                    'Отметьте темы для следующего занятия.',
                    style: text.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final topic in topics) ...[
                    const Divider(height: 1),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(topic.title),
                      subtitle: Text('${topic.entries.length} слов'),
                      value: data.selectedTopics.contains(topic.id),
                      onChanged: widget.busy
                          ? null
                          : (checked) async {
                              final ids = {...data.selectedTopics};
                              if (checked == true) {
                                ids.add(topic.id);
                              } else {
                                ids.remove(topic.id);
                              }
                              await _save(data.copyWith(selectedTopics: ids));
                            },
                    ),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(bottom: 10),
                      title: const Text('Смотреть слова'),
                      children: [
                        for (final entry in topic.entries)
                          ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.only(left: 12),
                            title: Text(entry.english),
                            subtitle: Text(entry.russian),
                          ),
                      ],
                    ),
                  ],
                  const Divider(height: 1),
                ] else ...[
                  Text('Оформление', style: text.titleMedium),
                  const SizedBox(height: 8),
                  RadioGroup<ThemeMode>(
                    groupValue: data.theme,
                    onChanged: (mode) {
                      if (!widget.busy && mode != null && mode != data.theme) {
                        _save(data.copyWith(theme: mode));
                      }
                    },
                    child: Column(
                      children: [
                        for (final (mode, label) in const [
                          (ThemeMode.system, 'Как в системе'),
                          (ThemeMode.light, 'Светлое'),
                          (ThemeMode.dark, 'Тёмное'),
                        ])
                          RadioListTile<ThemeMode>(
                            value: mode,
                            enabled: !widget.busy,
                            contentPadding: EdgeInsets.zero,
                            title: Text(label),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Сбросить статистику'),
                    trailing: const Icon(Icons.chevron_right),
                    enabled: !widget.busy && data.lessons > 0,
                    onTap: _reset,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (index) => setState(() => _tab = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.school_outlined),
              selectedIcon: Icon(Icons.school),
              label: 'Обучение',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book),
              label: 'Словарь',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Настройки',
            ),
          ],
        ),
      ),
    );
  }
}

class _Statistics extends StatelessWidget {
  const _Statistics({required this.data});

  final LearningState data;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final vocabularySize = topics.fold(
      0,
      (count, topic) => count + topic.entries.length,
    );
    final accuracy = data.answers == 0
        ? '—'
        : '${(100 * data.correct / data.answers).round()}%';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Прогресс', style: text.titleMedium),
          const SizedBox(height: 14),
          Text(
            '${data.knownWords.length} из $vocabularySize',
            style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text('Слов с верным ответом', style: text.bodyMedium),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: data.knownWords.length / vocabularySize,
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 32,
            runSpacing: 12,
            children: [
              _Metric('${data.lessons}', 'Занятий'),
              _Metric(accuracy, 'Точность'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: Theme.of(context).textTheme.titleLarge),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
