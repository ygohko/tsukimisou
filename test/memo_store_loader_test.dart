import 'dart:convert';

import 'package:test/test.dart';
import 'package:tsukimisou/models/memo.dart';
import 'package:tsukimisou/models/memo_store.dart';
import 'package:tsukimisou/models/memo_store_loader.dart';
import 'package:tsukimisou/models/memo_store_saver.dart';

void main() {
  group('MemoStoreLoader', () {
    final detailedDatePattern = RegExp(r'^\d{4}/\d{2}/\d{2} \d{2}:\d{2}$');

    MemoStore createPrePopulatedMemoStore() {
      final memoStore = MemoStore();
      final existing = Memo();
      existing.id = 'existing-id';
      existing.text = 'Existing memo';
      existing.setTags(['old-tag']);
      existing.name = 'Existing name';
      existing.viewingMode = 'TinyMarkdown';
      existing.conflicting = 7;
      memoStore.addMemo(existing);
      memoStore.removedMemoIds = ['old-removed'];
      memoStore.lastMerged = 999;
      memoStore.archiveHashes['2020'] = 'old-archive-hash';
      return memoStore;
    }

    group('version 1', () {
      test('should deserialize all fields and clear previous state', () {
        final memoStore = createPrePopulatedMemoStore();
        final loader = MemoStoreLoader(memoStore);
        final json = jsonEncode({
          'version': 1,
          'memos': [
            {
              'id': 'id-1',
              'lastModified': 1656491551473,
              'text': 'Memo 1',
              'tags': ['tag1', 'tag2'],
              'revision': 3,
              'lastMergedRevision': 2,
            },
            {
              'id': 'id-2',
              'lastModified': 1656491559999,
              'text': 'Memo 2',
              'tags': [],
              'revision': 1,
              'lastMergedRevision': 0,
            },
          ],
          'lastMerged': 1656491551473,
          'removedMemoIds': ['removed-1', 'removed-2'],
        });

        loader.deserialize(json);

        expect(memoStore.memos.length, 2);
        expect(memoStore.lastMerged, 1656491551473);
        expect(memoStore.removedMemoIds, ['removed-1', 'removed-2']);
        expect(memoStore.archiveHashes, isEmpty);

        final first = memoStore.memos[0];
        expect(first.id, 'id-1');
        expect(first.text, 'Memo 1');
        expect(first.tags, ['tag1', 'tag2']);
        expect(first.name, matches(detailedDatePattern));
        expect(first.viewingMode, 'Plain');
        expect(first.lastModified, 1656491551473);
        expect(first.revision, 3);
        expect(first.lastMergedRevision, 2);
        expect(first.beforeModifiedHash, '');
        expect(first.conflicting, 0);

        final second = memoStore.memos[1];
        expect(second.id, 'id-2');
        expect(second.text, 'Memo 2');
        expect(second.tags, isEmpty);
        expect(second.name, matches(detailedDatePattern));
        expect(second.viewingMode, 'Plain');
        expect(second.lastModified, 1656491559999);
        expect(second.revision, 1);
        expect(second.lastMergedRevision, 0);
        expect(second.beforeModifiedHash, '');
        expect(second.conflicting, 0);
      });

      test('should ignore non-string entries in tags and removedMemoIds', () {
        final memoStore = MemoStore();
        final loader = MemoStoreLoader(memoStore);
        final json = jsonEncode({
          'version': 1,
          'memos': [
            {
              'id': 'id-1',
              'lastModified': 1656491551473,
              'text': 'Memo 1',
              'tags': ['valid', 123, null, true, 'also-valid'],
              'revision': 1,
              'lastMergedRevision': 0,
            },
          ],
          'lastMerged': 1656491551473,
          'removedMemoIds': ['rem-1', 42, null, false, 'rem-2'],
        });

        loader.deserialize(json);

        expect(memoStore.memos[0].tags, ['valid', 'also-valid']);
        expect(memoStore.removedMemoIds, ['rem-1', 'rem-2']);
      });
    });

    group('version 2', () {
      test('should deserialize all fields including beforeModifiedHash', () {
        final memoStore = createPrePopulatedMemoStore();
        final loader = MemoStoreLoader(memoStore);
        final json = jsonEncode({
          'version': 2,
          'memos': [
            {
              'id': 'id-1',
              'lastModified': 1656491551473,
              'text': 'Memo V2',
              'tags': ['alpha', 'beta'],
              'revision': 4,
              'lastMergedRevision': 3,
              'beforeModifiedHash': 'hash-v2',
            },
          ],
          'lastMerged': 1656491551473,
          'removedMemoIds': ['removed-v2'],
        });

        loader.deserialize(json);

        expect(memoStore.memos.length, 1);
        expect(memoStore.lastMerged, 1656491551473);
        expect(memoStore.removedMemoIds, ['removed-v2']);
        expect(memoStore.archiveHashes, isEmpty);

        final memo = memoStore.memos[0];
        expect(memo.id, 'id-1');
        expect(memo.text, 'Memo V2');
        expect(memo.tags, ['alpha', 'beta']);
        expect(memo.name, matches(detailedDatePattern));
        expect(memo.viewingMode, 'Plain');
        expect(memo.lastModified, 1656491551473);
        expect(memo.revision, 4);
        expect(memo.lastMergedRevision, 3);
        expect(memo.beforeModifiedHash, 'hash-v2');
        expect(memo.conflicting, 0);
      });

      test('should ignore non-string entries in tags and removedMemoIds', () {
        final memoStore = MemoStore();
        final loader = MemoStoreLoader(memoStore);
        final json = jsonEncode({
          'version': 2,
          'memos': [
            {
              'id': 'id-1',
              'lastModified': 1656491551473,
              'text': 'Memo V2',
              'tags': [1, 'tag-a', null, 'tag-b'],
              'revision': 1,
              'lastMergedRevision': 0,
              'beforeModifiedHash': 'hash-v2',
            },
          ],
          'lastMerged': 0,
          'removedMemoIds': [null, 'rem-v2', 99],
        });

        loader.deserialize(json);

        expect(memoStore.memos[0].tags, ['tag-a', 'tag-b']);
        expect(memoStore.removedMemoIds, ['rem-v2']);
      });
    });

    group('version 3', () {
      test('should deserialize all fields including name and viewingMode', () {
        final memoStore = createPrePopulatedMemoStore();
        final loader = MemoStoreLoader(memoStore);
        final json = jsonEncode({
          'version': 3,
          'memos': [
            {
              'id': 'id-1',
              'lastModified': 1656491551473,
              'text': '# Heading',
              'tags': ['md', 'work'],
              'name': 'Markdown Memo',
              'viewingMode': 'TinyMarkdown',
              'revision': 5,
              'lastMergedRevision': 4,
              'beforeModifiedHash': 'hash-v3',
            },
          ],
          'lastMerged': 1656491551473,
          'removedMemoIds': ['removed-v3'],
        });

        loader.deserialize(json);

        expect(memoStore.memos.length, 1);
        expect(memoStore.lastMerged, 1656491551473);
        expect(memoStore.removedMemoIds, ['removed-v3']);
        expect(memoStore.archiveHashes, isEmpty);

        final memo = memoStore.memos[0];
        expect(memo.id, 'id-1');
        expect(memo.text, '# Heading');
        expect(memo.tags, ['md', 'work']);
        expect(memo.name, 'Markdown Memo');
        expect(memo.viewingMode, 'TinyMarkdown');
        expect(memo.lastModified, 1656491551473);
        expect(memo.revision, 5);
        expect(memo.lastMergedRevision, 4);
        expect(memo.beforeModifiedHash, 'hash-v3');
        expect(memo.conflicting, 0);
      });

      test('should ignore non-string entries in tags and removedMemoIds', () {
        final memoStore = MemoStore();
        final loader = MemoStoreLoader(memoStore);
        final json = jsonEncode({
          'version': 3,
          'memos': [
            {
              'id': 'id-1',
              'lastModified': 1656491551473,
              'text': 'Memo V3',
              'tags': ['t1', 123, null, 't2'],
              'name': 'Name',
              'viewingMode': 'Plain',
              'revision': 1,
              'lastMergedRevision': 0,
              'beforeModifiedHash': 'hash-v3',
            },
          ],
          'lastMerged': 0,
          'removedMemoIds': ['r1', true, 'r2'],
        });

        loader.deserialize(json);

        expect(memoStore.memos[0].tags, ['t1', 't2']);
        expect(memoStore.removedMemoIds, ['r1', 'r2']);
      });
    });

    group('version 4', () {
      test('should deserialize all fields including archiveHashes', () {
        final memoStore = createPrePopulatedMemoStore();
        final loader = MemoStoreLoader(memoStore);
        final json = jsonEncode({
          'version': 4,
          'memos': [
            {
              'id': 'id-1',
              'lastModified': 1656491551473,
              'text': 'Memo V4',
              'tags': ['tag-v4'],
              'name': 'Name V4',
              'viewingMode': 'TinyMarkdown',
              'revision': 6,
              'lastMergedRevision': 5,
              'beforeModifiedHash': 'hash-v4',
            },
          ],
          'lastMerged': 1656491551473,
          'removedMemoIds': ['removed-v4'],
          'archiveHashes': {
            '2023': 'hash-2023',
            '2024': 'hash-2024',
          },
        });

        loader.deserialize(json);

        expect(memoStore.memos.length, 1);
        expect(memoStore.lastMerged, 1656491551473);
        expect(memoStore.removedMemoIds, ['removed-v4']);
        expect(memoStore.archiveHashes, {
          '2023': 'hash-2023',
          '2024': 'hash-2024',
        });

        final memo = memoStore.memos[0];
        expect(memo.id, 'id-1');
        expect(memo.text, 'Memo V4');
        expect(memo.tags, ['tag-v4']);
        expect(memo.name, 'Name V4');
        expect(memo.viewingMode, 'TinyMarkdown');
        expect(memo.lastModified, 1656491551473);
        expect(memo.revision, 6);
        expect(memo.lastMergedRevision, 5);
        expect(memo.beforeModifiedHash, 'hash-v4');
        expect(memo.conflicting, 0);
      });

      test('should clear archiveHashes when archiveHashes is null or omitted',
          () {
        final memoStore = createPrePopulatedMemoStore();
        final loader = MemoStoreLoader(memoStore);
        final jsonWithNull = jsonEncode({
          'version': 4,
          'memos': [],
          'lastMerged': 0,
          'removedMemoIds': [],
          'archiveHashes': null,
        });

        loader.deserialize(jsonWithNull);
        expect(memoStore.archiveHashes, isEmpty);

        memoStore.archiveHashes['2021'] = 'hash-2021';
        final jsonWithoutKey = jsonEncode({
          'version': 4,
          'memos': [],
          'lastMerged': 0,
          'removedMemoIds': [],
        });

        loader.deserialize(jsonWithoutKey);
        expect(memoStore.archiveHashes, isEmpty);
      });

      test(
          'should ignore non-string entries in tags, removedMemoIds, and archiveHashes',
          () {
        final memoStore = MemoStore();
        final loader = MemoStoreLoader(memoStore);
        final json = jsonEncode({
          'version': 4,
          'memos': [
            {
              'id': 'id-1',
              'lastModified': 1656491551473,
              'text': 'Memo V4',
              'tags': ['ok', 1, null],
              'name': 'Name',
              'viewingMode': 'Plain',
              'revision': 1,
              'lastMergedRevision': 0,
              'beforeModifiedHash': '',
            },
          ],
          'lastMerged': 0,
          'removedMemoIds': [123, 'rem-ok'],
          'archiveHashes': {
            '2023': 'valid-hash',
            '2024': 12345,
            '2025': null,
            '2026': true,
          },
        });

        loader.deserialize(json);

        expect(memoStore.memos[0].tags, ['ok']);
        expect(memoStore.removedMemoIds, ['rem-ok']);
        expect(memoStore.archiveHashes, {'2023': 'valid-hash'});
      });
    });

    group('version 5', () {
      test('should deserialize all fields including conflicting across memos',
          () {
        final memoStore = createPrePopulatedMemoStore();
        final loader = MemoStoreLoader(memoStore);
        final json = jsonEncode({
          'version': 5,
          'memos': [
            {
              'id': 'id-1',
              'lastModified': 1656491551473,
              'text': 'Conflicting memo',
              'tags': ['a', 'b'],
              'name': 'Memo 1',
              'viewingMode': 'Plain',
              'revision': 7,
              'lastMergedRevision': 6,
              'beforeModifiedHash': 'hash-1',
              'conflicting': 11,
            },
            {
              'id': 'id-2',
              'lastModified': 1656491559999,
              'text': 'Normal memo',
              'tags': ['c'],
              'name': 'Memo 2',
              'viewingMode': 'TinyMarkdown',
              'revision': 2,
              'lastMergedRevision': 2,
              'beforeModifiedHash': 'hash-2',
              'conflicting': 0,
            },
          ],
          'lastMerged': 1656491551473,
          'removedMemoIds': ['removed-1', 'removed-2'],
          'archiveHashes': {
            '2024': 'hash-2024',
            '2025': 'hash-2025',
          },
        });

        loader.deserialize(json);

        expect(memoStore.memos.length, 2);
        expect(memoStore.lastMerged, 1656491551473);
        expect(memoStore.removedMemoIds, ['removed-1', 'removed-2']);
        expect(memoStore.archiveHashes, {
          '2024': 'hash-2024',
          '2025': 'hash-2025',
        });

        final first = memoStore.memos[0];
        expect(first.id, 'id-1');
        expect(first.text, 'Conflicting memo');
        expect(first.tags, ['a', 'b']);
        expect(first.name, 'Memo 1');
        expect(first.viewingMode, 'Plain');
        expect(first.lastModified, 1656491551473);
        expect(first.revision, 7);
        expect(first.lastMergedRevision, 6);
        expect(first.beforeModifiedHash, 'hash-1');
        expect(first.conflicting, 11);

        final second = memoStore.memos[1];
        expect(second.id, 'id-2');
        expect(second.text, 'Normal memo');
        expect(second.tags, ['c']);
        expect(second.name, 'Memo 2');
        expect(second.viewingMode, 'TinyMarkdown');
        expect(second.lastModified, 1656491559999);
        expect(second.revision, 2);
        expect(second.lastMergedRevision, 2);
        expect(second.beforeModifiedHash, 'hash-2');
        expect(second.conflicting, 0);
      });

      test('should clear memos and archiveHashes when empty or null', () {
        final memoStore = createPrePopulatedMemoStore();
        final loader = MemoStoreLoader(memoStore);
        final json = jsonEncode({
          'version': 5,
          'memos': [],
          'lastMerged': 0,
          'removedMemoIds': [],
          'archiveHashes': null,
        });

        loader.deserialize(json);

        expect(memoStore.memos, isEmpty);
        expect(memoStore.removedMemoIds, isEmpty);
        expect(memoStore.archiveHashes, isEmpty);
        expect(memoStore.lastMerged, 0);
      });

      test(
          'should ignore non-string entries in tags, removedMemoIds, and archiveHashes',
          () {
        final memoStore = MemoStore();
        final loader = MemoStoreLoader(memoStore);
        final json = jsonEncode({
          'version': 5,
          'memos': [
            {
              'id': 'id-1',
              'lastModified': 1656491551473,
              'text': 'Memo V5',
              'tags': ['ok', 42, null, false],
              'name': 'Name',
              'viewingMode': 'Plain',
              'revision': 1,
              'lastMergedRevision': 0,
              'beforeModifiedHash': '',
              'conflicting': 7,
            },
          ],
          'lastMerged': 0,
          'removedMemoIds': [null, 'rem-1', 100],
          'archiveHashes': {
            '2025': 'hash-2025',
            '2026': 999,
            '2027': null,
          },
        });

        loader.deserialize(json);

        expect(memoStore.memos[0].tags, ['ok']);
        expect(memoStore.removedMemoIds, ['rem-1']);
        expect(memoStore.archiveHashes, {'2025': 'hash-2025'});
      });

      test('should round-trip with MemoStoreSaver', () {
        final original = MemoStore();
        final memo1 = Memo();
        memo1.text = 'First memo';
        memo1.setTags(['tag1', 'tag2']);
        memo1.name = 'First';
        memo1.viewingMode = 'TinyMarkdown';
        memo1.beforeModifiedHash = 'hash-1';
        memo1.conflicting = 7;
        original.addMemo(memo1);

        final memo2 = Memo();
        memo2.text = 'Second memo';
        memo2.setTags([]);
        memo2.name = 'Second';
        memo2.viewingMode = 'Plain';
        memo2.beforeModifiedHash = 'hash-2';
        memo2.conflicting = 0;
        original.addMemo(memo2);

        original.removedMemoIds = ['removed-a', 'removed-b'];
        original.lastMerged = 1700000000000;
        original.archiveHashes['2024'] = 'archive-hash-2024';

        final serialized = MemoStoreSaver(original).serialize();
        final restored = MemoStore();
        MemoStoreLoader(restored).deserialize(serialized);

        expect(restored.hash, original.hash);
        expect(restored.memos.length, 2);
        expect(restored.memos[0].conflicting, 7);
        expect(restored.memos[1].conflicting, 0);
        expect(restored.removedMemoIds, ['removed-a', 'removed-b']);
        expect(restored.lastMerged, 1700000000000);
        expect(restored.archiveHashes, {'2024': 'archive-hash-2024'});
      });
    });

    group('incompatible versions', () {
      test('should throw FileNotCompatibleException for versions greater than 5',
          () {
        final memoStore = MemoStore();
        final loader = MemoStoreLoader(memoStore);
        final json = jsonEncode({
          'version': 6,
          'memos': [],
          'lastMerged': 0,
          'removedMemoIds': [],
          'archiveHashes': {},
        });

        expect(
          () => loader.deserialize(json),
          throwsA(
            isA<FileNotCompatibleException>().having(
              (e) => e.message,
              'message',
              'File not compatible.',
            ),
          ),
        );
      });
    });
  });
}
