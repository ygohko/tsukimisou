import 'package:flutter_test/flutter_test.dart';
import 'package:tsukimisou/models/diff_generator.dart';

void main() {
  group('DiffGenerator', () {
    test('should return input text when texts are identical', () {
      final generator = DiffGenerator(
        '''hello
world
''',
        '''hello
world
''',
      );
      generator.execute();
      const expected = '''hello
world
''';
      expect(generator.result, expected);
    });

    test('should generate diff for insertion', () {
      final generator = DiffGenerator(
        '''hello
world
''',
        '''hello
new
world
''',
      );
      generator.execute();
      const expected = '''This memo has conflicts.

hello
<<<<<<< Cloud
new
<<<<<<<
world
''';
      expect(generator.result, equals(expected));
    });

    test('should generate diff for insertion (no trailing LF)', () {
      final generator = DiffGenerator(
        '''hello
world''',
        '''hello
new
world''',
      );
      generator.execute();
      const expected = '''This memo has conflicts.

hello
<<<<<<< Cloud
new
<<<<<<<
world''';
      expect(generator.result, equals(expected));
    });

    test('should generate diff for deletion', () {
      final generator = DiffGenerator(
        '''hello
new
world
''',
        '''hello
world
''',
      );
      generator.execute();
      const expected = '''This memo has conflicts.

hello
>>>>>>> Local
new
>>>>>>>
world
''';
      expect(generator.result, equals(expected));
    });

    test('should generate diff for replacement', () {
      final generator = DiffGenerator(
        '''hello
old
world
''',
        '''hello
new
world
''',
      );
      generator.execute();
      const expected = '''This memo has conflicts.

hello
<<<<<<< Cloud
new
<<<<<<<
>>>>>>> Local
old
>>>>>>>
world
''';
      expect(generator.result, equals(expected));
    });

    test('should generate diff for complex changes', () {
      final generator = DiffGenerator(
        '''first
second
third
''',
        '''first
-second-
third
fourth
''',
      );
      generator.execute();
      const expected = '''This memo has conflicts.

first
<<<<<<< Cloud
-second-
<<<<<<<
>>>>>>> Local
second
>>>>>>>
third
<<<<<<< Cloud
fourth
<<<<<<<
''';
      expect(generator.result, equals(expected));
    });

    test('should handle texts without trailing newline', () {
      final generator = DiffGenerator(
        '''hello
world''',
        '''hello
new
world''',
      );
      generator.execute();
      const expected = '''This memo has conflicts.

hello
<<<<<<< Cloud
new
<<<<<<<
world''';
      expect(generator.result, equals(expected));
    });

    group('marker length', () {
      test('should keep default length when texts contain shorter markers',
          () {
        final generator = DiffGenerator(
          '''hello
<<<<<<
>>>>>>
world
''',
          '''hello
<<<<<<
>>>>>>
new
world
''',
        );
        generator.execute();
        const expected = '''This memo has conflicts.

hello
<<<<<<
>>>>>>
<<<<<<< Cloud
new
<<<<<<<
world
''';
        expect(generator.result, equals(expected));
      });

      test('should extend markers when local text contains "<" marker', () {
        final generator = DiffGenerator(
          '''hello
<<<<<<<
world
''',
          '''hello
world
''',
        );
        generator.execute();
        const expected = '''This memo has conflicts.

hello
>>>>>>>>>>> Local
<<<<<<<
>>>>>>>>>>>
world
''';
        expect(generator.result, equals(expected));
      });

      test('should extend markers when cloud text contains ">" marker', () {
        final generator = DiffGenerator(
          '''hello
world
''',
          '''hello
>>>>>>>
world
''',
        );
        generator.execute();
        const expected = '''This memo has conflicts.

hello
<<<<<<<<<<< Cloud
>>>>>>>
<<<<<<<<<<<
world
''';
        expect(generator.result, equals(expected));
      });

      test('should extend markers when unchanged lines contain markers', () {
        final generator = DiffGenerator(
          '''hello
<<<<<<<
world
''',
          '''hello
<<<<<<<
new
world
''',
        );
        generator.execute();
        const expected = '''This memo has conflicts.

hello
<<<<<<<
<<<<<<<<<<< Cloud
new
<<<<<<<<<<<
world
''';
        expect(generator.result, equals(expected));
      });

      test('should extend markers when marker appears in the middle of a line',
          () {
        final generator = DiffGenerator(
          '''hello
foo<<<<<<<bar
world
''',
          '''hello
foo<<<<<<<bar
new
world
''',
        );
        generator.execute();
        const expected = '''This memo has conflicts.

hello
foo<<<<<<<bar
<<<<<<<<<<< Cloud
new
<<<<<<<<<<<
world
''';
        expect(generator.result, equals(expected));
      });

      test('should extend markers repeatedly until they do not collide', () {
        final generator = DiffGenerator(
          '''hello
<<<<<<<<<<<
world
''',
          '''hello
<<<<<<<<<<<
new
world
''',
        );
        generator.execute();
        const expected = '''This memo has conflicts.

hello
<<<<<<<<<<<
<<<<<<<<<<<<<<< Cloud
new
<<<<<<<<<<<<<<<
world
''';
        expect(generator.result, equals(expected));
      });

      test('should extend markers with no trailing LF', () {
        final generator = DiffGenerator(
          '''hello
>>>>>>>
world''',
          '''hello
>>>>>>>
new
world''',
        );
        generator.execute();
        const expected = '''This memo has conflicts.

hello
>>>>>>>
<<<<<<<<<<< Cloud
new
<<<<<<<<<<<
world''';
        expect(generator.result, equals(expected));
      });

      test('should not change identical texts that contain markers', () {
        const text = '''hello
<<<<<<< Cloud
new
<<<<<<<
world
''';
        final generator = DiffGenerator(text, text);
        generator.execute();
        expect(generator.result, equals(text));
      });

      test('should use longer markers when merging an already conflicted text',
          () {
        final first = DiffGenerator(
          '''hello
old
''',
          '''hello
new
''',
        );
        first.execute();
        final conflicted = first.result!;

        final second = DiffGenerator(conflicted, '${conflicted}added\n');
        second.execute();
        final expected = '''This memo has conflicts.

$conflicted<<<<<<<<<<< Cloud
added
<<<<<<<<<<<
''';
        expect(second.result, equals(expected));
      });
    });
  });
}
