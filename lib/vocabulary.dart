import 'dart:math';

typedef Entry = ({String english, String russian});

class Topic {
  const Topic(this.id, this.title, this.entries);

  final String id;
  final String title;
  final List<Entry> entries;
}

const topics = [
  Topic('everyday', 'Повседневная жизнь', [
    (english: 'morning', russian: 'утро'),
    (english: 'breakfast', russian: 'завтрак'),
    (english: 'key', russian: 'ключ'),
    (english: 'wallet', russian: 'кошелёк'),
    (english: 'umbrella', russian: 'зонт'),
    (english: 'appointment', russian: 'встреча по записи'),
    (english: 'errand', russian: 'поручение'),
    (english: 'neighbour', russian: 'сосед'),
  ]),
  Topic('travel', 'Путешествия', [
    (english: 'ticket', russian: 'билет'),
    (english: 'luggage', russian: 'багаж'),
    (english: 'passport', russian: 'паспорт'),
    (english: 'departure', russian: 'отправление'),
    (english: 'arrival', russian: 'прибытие'),
    (english: 'boarding pass', russian: 'посадочный талон'),
    (english: 'delay', russian: 'задержка'),
    (english: 'destination', russian: 'пункт назначения'),
  ]),
  Topic('food', 'Еда и напитки', [
    (english: 'bread', russian: 'хлеб'),
    (english: 'cheese', russian: 'сыр'),
    (english: 'onion', russian: 'лук'),
    (english: 'cucumber', russian: 'огурец'),
    (english: 'lemonade', russian: 'лимонад'),
    (english: 'oatmeal', russian: 'овсяная каша'),
    (english: 'mineral water', russian: 'минеральная вода'),
    (english: 'strawberry', russian: 'клубника'),
  ]),
  Topic('city', 'Город', [
    (english: 'bridge', russian: 'мост'),
    (english: 'square', russian: 'площадь'),
    (english: 'library', russian: 'библиотека'),
    (english: 'pavement', russian: 'тротуар'),
    (english: 'crossroads', russian: 'перекрёсток'),
    (english: 'bus stop', russian: 'автобусная остановка'),
    (english: 'traffic lights', russian: 'светофор'),
    (english: 'pedestrian crossing', russian: 'пешеходный переход'),
  ]),
  Topic('study', 'Учёба', [
    (english: 'notebook', russian: 'тетрадь'),
    (english: 'lesson', russian: 'урок'),
    (english: 'homework', russian: 'домашнее задание'),
    (english: 'semester', russian: 'семестр'),
    (english: 'scholarship', russian: 'стипендия'),
    (english: 'exam', russian: 'экзамен'),
    (english: 'textbook', russian: 'учебник'),
    (english: 'grade', russian: 'оценка'),
  ]),
  Topic('nature', 'Природа', [
    (english: 'forest', russian: 'лес'),
    (english: 'river', russian: 'река'),
    (english: 'mountain', russian: 'гора'),
    (english: 'meadow', russian: 'луг'),
    (english: 'waterfall', russian: 'водопад'),
    (english: 'shore', russian: 'берег'),
    (english: 'valley', russian: 'долина'),
    (english: 'island', russian: 'остров'),
  ]),
];

typedef Question = ({Topic topic, Entry entry, List<String> options});
typedef LessonResult = ({int correct, int total, Set<String> knownWords});

List<Question> buildLesson(Iterable<Topic> selected, {Random? random}) {
  final shuffle = random ?? Random();
  final questions = <Question>[];
  for (final topic in selected) {
    for (final entry in topic.entries) {
      final alternatives = [
        for (final other in topic.entries)
          if (other.russian != entry.russian) other.russian,
      ]..shuffle(shuffle);
      questions.add((
        topic: topic,
        entry: entry,
        options: [entry.russian, ...alternatives.take(3)]..shuffle(shuffle),
      ));
    }
  }
  return questions..shuffle(shuffle);
}
