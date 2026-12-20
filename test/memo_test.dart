import 'package:test/test.dart';
import 'package:tsukimisou/models/memo.dart';

void main() {
  group('Memo', () {
    test('Memo should be created.', () {
      final memo = Memo();
      expect(memo, isNotNull);
    });

    test('Memo.id should be get and set.', () {
      final memo = Memo();
      expect(memo.id, isNot(''));
      memo.id = '12345';
      expect(memo.id, '12345');
    });

    test('Memo.lastModified should be get and set.', () {
      final memo = Memo();
      expect(memo.lastModified, 0);
      memo.lastModified = 1;
      expect(memo.lastModified, 1);
    });

    test('Memo.text should be get and set.', () {
      final memo = Memo();
      expect(memo.text, '');
      memo.text = 'This is a test.';
      expect(memo.text, 'This is a test.');
    });

    test('Memo.tags should be get and setTags() should be executed.', () {
      final memo = Memo();
      expect(memo.tags, []);
      memo.setTags(['This is a test.']);
      expect(memo.tags, ['This is a test.']);
    });

    test(
        'Memo.setTags() should update lastModified if updatesLastModified is true or omitted.',
        () {
      final memo = Memo();
      expect(memo.lastModified, 0);
      memo.setTags(['a']);
      expect(memo.lastModified, isNot(0));
    });

    test(
        'Memo.setTags() should not update lastModified if updatesLastModified is false.',
        () {
      final memo = Memo();
      expect(memo.lastModified, 0);
      memo.setTags(['a'], updatesLastModified: false);
      expect(memo.lastModified, 0);
    });

    test('Memo.name should be get and set.', () {
      final memo = Memo();
      expect(memo.name, '');
      memo.name = 'Hello, World!';
      expect(memo.name, 'Hello, World!');
    });

    test('Memo.viewingMode should be get and set.', () {
      final memo = Memo();
      expect(memo.viewingMode, 'Plain');
      memo.viewingMode = 'TinyMarkdown';
      expect(memo.viewingMode, 'TinyMarkdown');
    });

    test('Memo.revision should be get and set.', () {
      final memo = Memo();
      expect(memo.revision, 0);
      memo.revision = 1;
      expect(memo.revision, 1);
    });

    test('Memo.lastMergedRevision should be get and set.', () {
      final memo = Memo();
      expect(memo.lastMergedRevision, 0);
      memo.lastMergedRevision = 1;
      expect(memo.lastMergedRevision, 1);
    });

    test('Memo.beforeModifiedHash should be get and set.', () {
      final memo = Memo();
      expect(memo.beforeModifiedHash, '');
      memo.beforeModifiedHash = 'abc123';
      expect(memo.beforeModifiedHash, 'abc123');
    });

    test('Memo.archiveName should be get and set.', () {
      final memo = Memo();
      expect(memo.archiveName, isNull);
      memo.archiveName = '2023';
      expect(memo.archiveName, '2023');
    });

    test('copy should copy archiveName properly.', () {
      final memo = Memo();
      memo.archiveName = '2023';
      final copied = memo.copy();
      expect(copied.archiveName, '2023');
    });

    test('Memo.conflicting should be zero when created.', () {
      final memo = Memo();
      expect(memo.conflicting, 0);
    });

    test('Memo.conflicting should be get and set.', () {
      final memo = Memo();
      memo.conflicting = 7;
      expect(memo.conflicting, 7);
    });

    test('Memo.conflicting should not affect revision or lastModified.', () {
      final memo = Memo();
      memo.conflicting = 7;
      expect(memo.revision, 0);
      expect(memo.lastModified, 0);
    });

    test('copy should copy conflicting properly.', () {
      final memo = Memo();
      memo.conflicting = 11;
      final copied = memo.copy();
      expect(copied.conflicting, 11);
    });

    test('toSerializable should include conflicting.', () {
      final memo = Memo();
      expect(memo.toSerializable()['conflicting'], 0);
      memo.conflicting = 11;
      expect(memo.toSerializable()['conflicting'], 11);
    });
  });
}
