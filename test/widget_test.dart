import 'package:dsa_learning_app/models/topic_lesson.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TopicLessonsRepository contains all 8 ordered DSA topics', () {
    const lessons = TopicLessonsRepository.defaultLessons;

    expect(lessons.length, 8);
    expect(lessons.first.id, 'arrays');
    expect(lessons.last.id, 'dp');
  });

  test('TopicLesson toMap and fromMap preserve all fields', () {
    final original = TopicLessonsRepository.defaultLessons.first;
    final restored = TopicLesson.fromMap(original.id, original.toMap());

    expect(restored.id, original.id);
    expect(restored.title, original.title);
    expect(restored.visualizerKey, original.visualizerKey);
    expect(restored.complexities.length, original.complexities.length);
  });
}