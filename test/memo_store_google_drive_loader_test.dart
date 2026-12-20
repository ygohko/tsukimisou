import 'package:test/test.dart';
import 'package:tsukimisou/models/memo.dart';
import 'package:tsukimisou/models/memo_store.dart';
import 'package:tsukimisou/models/memo_store_google_drive_loader.dart';
import 'package:tsukimisou/models/memo_store_google_drive_saver.dart';
import 'package:tsukimisou/models/memo_store_loader.dart';

void main() {
  group('MemoStoreGoogleDriveLoader', () {
    test(
        'MemoStoreGoogleDriveLoader should be created from memo store and file name',
        () {
      expect(MemoStoreGoogleDriveLoader(MemoStore(), 'test.json'), isNotNull);
    });

    test('should load from version 3 JSON', () {
      final memoStore = MemoStore();
      memoStore.archiveHashes['dummy'] = 'dummy_hash';
      final loader = MemoStoreGoogleDriveLoader(memoStore, 'test.json');
      const json =
          '{"version":3,"memos":[{"id":"123","lastModified":1656491551473,"text":"This is a test.","tags":[],"name":"Hello, World","viewingMode":"Plain","revision":1,"lastMergedRevision":0,"beforeModifiedHash":"12345"}],"lastMerged":1656491551473,"removedMemoIds":[]}';
      loader.deserialize(json);
      expect(memoStore.memos.length, 1);
      expect(memoStore.memos[0].text, 'This is a test.');
      expect(memoStore.memos[0].conflicting, 0);
      expect(memoStore.archiveHashes.isEmpty, isTrue);
    });

    test('should load from version 4 JSON', () {
      final memoStore = MemoStore();
      final loader = MemoStoreGoogleDriveLoader(memoStore, 'test.json');
      const json =
          '{"version":4,"memos":[{"id":"123","lastModified":1656491551473,"text":"This is a test.","tags":[],"name":"Hello, World","viewingMode":"Plain","revision":1,"lastMergedRevision":0,"beforeModifiedHash":"12345"}],"lastMerged":1656491551473,"removedMemoIds":[],"archiveHashes":{"test_archive":"testhash"}}';
      loader.deserialize(json);
      expect(memoStore.memos.length, 1);
      expect(memoStore.memos[0].text, 'This is a test.');
      expect(memoStore.memos[0].conflicting, 0);
      expect(memoStore.archiveHashes.length, 1);
      expect(memoStore.archiveHashes['test_archive'], 'testhash');
    });

    test('should load from version 5 JSON', () {
      final memoStore = MemoStore();
      final loader = MemoStoreGoogleDriveLoader(memoStore, 'test.json');
      const json =
          '{"version":5,"memos":[{"id":"123","lastModified":1656491551473,"text":"This is a test.","tags":[],"name":"Hello, World","viewingMode":"Plain","revision":1,"lastMergedRevision":0,"beforeModifiedHash":"12345","conflicting":7}],"lastMerged":1656491551473,"removedMemoIds":[],"archiveHashes":{"test_archive":"testhash"}}';
      loader.deserialize(json);
      expect(memoStore.memos.length, 1);
      expect(memoStore.memos[0].text, 'This is a test.');
      expect(memoStore.memos[0].conflicting, 7);
      expect(memoStore.archiveHashes.length, 1);
      expect(memoStore.archiveHashes['test_archive'], 'testhash');
    });

    test('should load version 5 JSON with non-conflicting memo', () {
      final memoStore = MemoStore();
      final loader = MemoStoreGoogleDriveLoader(memoStore, 'test.json');
      const json =
          '{"version":5,"memos":[{"id":"123","lastModified":1656491551473,"text":"This is a test.","tags":[],"name":"Hello, World","viewingMode":"Plain","revision":1,"lastMergedRevision":0,"beforeModifiedHash":"12345","conflicting":0}],"lastMerged":1656491551473,"removedMemoIds":[],"archiveHashes":{}}';
      loader.deserialize(json);
      expect(memoStore.memos[0].conflicting, 0);
    });

    test('should throw FileNotCompatibleException for unknown version', () {
      final memoStore = MemoStore();
      final loader = MemoStoreGoogleDriveLoader(memoStore, 'test.json');
      const json =
          '{"version":6,"memos":[],"lastMerged":0,"removedMemoIds":[],"archiveHashes":{}}';
      expect(() => loader.deserialize(json),
          throwsA(isA<FileNotCompatibleException>()));
    });

    test('should restore memos serialized by saver', () {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.text = 'This is a test.';
      memo.setTags(['a', 'b']);
      memo.name = 'Hello, World';
      memo.viewingMode = 'TinyMarkdown';
      memo.beforeModifiedHash = '12345';
      memo.conflicting = 11;
      memoStore.addMemo(memo);
      memoStore.removedMemoIds.add('456');
      memoStore.lastMerged = 1656491551473;
      memoStore.archiveHashes['test_archive'] = 'testhash';
      final json = MemoStoreGoogleDriveSaver(memoStore, 'test.json').serialize();

      final loadedMemoStore = MemoStore();
      MemoStoreGoogleDriveLoader(loadedMemoStore, 'test.json')
          .deserialize(json);
      expect(loadedMemoStore.memos.length, 1);
      final loaded = loadedMemoStore.memos[0];
      expect(loaded.id, memo.id);
      expect(loaded.text, memo.text);
      expect(loaded.tags, memo.tags);
      expect(loaded.name, memo.name);
      expect(loaded.viewingMode, memo.viewingMode);
      expect(loaded.lastModified, memo.lastModified);
      expect(loaded.revision, memo.revision);
      expect(loaded.lastMergedRevision, memo.lastMergedRevision);
      expect(loaded.beforeModifiedHash, memo.beforeModifiedHash);
      expect(loaded.conflicting, 11);
      expect(loadedMemoStore.removedMemoIds, ['456']);
      expect(loadedMemoStore.lastMerged, 1656491551473);
      expect(loadedMemoStore.archiveHashes['test_archive'], 'testhash');
      expect(loadedMemoStore.hash, memoStore.hash);
    });
  });
}
