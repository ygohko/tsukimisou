import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';
import 'package:tsukimisou/models/memo.dart';
import 'package:tsukimisou/models/memo_store.dart';

void main() {
  group('MemoStore', () {
    test('MemoStore should have zero memos when created.', () {
      expect(MemoStore().memos.length, 0);
    });

    test('MemoStore should have a memo when memo is added.', () {
      final memoStore = MemoStore();
      expect(memoStore.memos.length, 0);
      final memo = Memo();
      memo.text = 'This is a memo.';
      memoStore.addMemo(memo);
      expect(memoStore.memos.length, 1);
    });

    test('MemoStore should have zero memos when memo is removed.', () {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.text = 'This is a memo.';
      memoStore.addMemo(memo);
      memoStore.removeMemo(memo);
      expect(memoStore.memos.length, 0);
    });

    test('MemoStore should store removed memo IDs when memo is removed.', () {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.text = 'This is a memo.';
      memoStore.addMemo(memo);
      memoStore.removeMemo(memo);
      expect(memoStore.removedMemoIds.length, 1);
      expect(memoStore.removedMemoIds[0], memo.id);
    });

    test('MemoStore should have zero memos when cleared.', () {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.text = 'This is a memo.';
      memoStore.addMemo(memo);
      memoStore.clearMemos();
      expect(memoStore.memos.length, 0);
    });

    test('copy should create a deep copy of the memo store', () {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.text = 'Original memo';
      memoStore.addMemo(memo);
      memoStore.removedMemoIds.add('removed-id');
      memoStore.lastMerged = 12345;
      memoStore.archiveHashes['test_archive'] = 'testhash';
      final archivedMemoStore = MemoStore();
      final archivedMemo = Memo();
      archivedMemo.text = 'archived';
      archivedMemoStore.addMemo(archivedMemo);
      memoStore.archiveMemoStores['test_archive'] = archivedMemoStore;

      final newMemoStore = memoStore.copy();

      // Check original properties
      expect(newMemoStore.memos.length, 1);
      expect(newMemoStore.memos[0].text, 'Original memo');
      expect(identical(newMemoStore.memos[0], memo), isFalse);
      expect(newMemoStore.removedMemoIds.length, 1);
      expect(newMemoStore.removedMemoIds[0], 'removed-id');
      expect(newMemoStore.lastMerged, 12345);

      // Check new archive properties
      expect(newMemoStore.archiveHashes.length, 1);
      expect(newMemoStore.archiveHashes['test_archive'], 'testhash');
      expect(newMemoStore.archiveMemoStores.length, 1);
      expect(newMemoStore.archiveMemoStores['test_archive'], isNotNull);
      expect(newMemoStore.archiveMemoStores['test_archive']!.memos.length, 1);
      expect(
        newMemoStore.archiveMemoStores['test_archive']!.memos[0].text,
        'archived',
      );
      expect(
        identical(
          newMemoStore.archiveMemoStores['test_archive'],
          archivedMemoStore,
        ),
        isFalse,
      );

      // Modify original and check if copy is unaffected
      memoStore.memos[0].text = 'Modified memo';
      memoStore.archiveMemoStores['test_archive']!.memos[0].text =
          'modified archived';
      expect(newMemoStore.memos[0].text, 'Original memo');
      expect(
        newMemoStore.archiveMemoStores['test_archive']!.memos[0].text,
        'archived',
      );
    });

    test('toSerializable should include archiveHashes and version 5', () {
      final memoStore = MemoStore();
      memoStore.archiveHashes['test_archive'] = 'testhash';
      final serializable = memoStore.toSerializable();
      expect(serializable['version'], 5);
      expect(serializable['archiveHashes'], isNotNull);
      expect(serializable['archiveHashes']['test_archive'], 'testhash');
    });

    test('hash should return a SHA-256 hash string', () {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.text = 'This is a test memo';
      memoStore.addMemo(memo);

      final Map<String, dynamic> serializable = {
        'version': 5,
        'memos': [memo.toSerializable()],
        'lastMerged': 0,
        'removedMemoIds': [],
        'archiveHashes': <String, String>{},
      };
      final jsonString = json.encode(serializable);
      final bytes = utf8.encode(jsonString);
      final expectedHash = sha256.convert(bytes).toString();

      expect(memoStore.hash, expectedHash);
      // SHA-256 hash string is 64 characters long
      expect(memoStore.hash.length, 64);
    });

    test('MemoStore.memoFromId should return memo that has given ID.', () {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.text = 'This is a memo.';
      final id = memo.id;
      memoStore.addMemo(memo);
      final aMemo = memoStore.memoFromId(id);
      expect(identical(aMemo, memo), true);
    });

    test('MemoStore.memoFromId should return memo that has given name.', () {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.text = 'This is a memo.';
      memo.name = 'TestMemo';
      memoStore.addMemo(memo);
      final aMemo = memoStore.memoFromName('TestMemo');
      expect(identical(aMemo, memo), true);
    });

    test(
        'MemoStore.memos should return and accept memos that is stored by memo store.',
        () {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.text = 'This is a memo.';
      memoStore.addMemo(memo);
      final memos = memoStore.memos;
      expect(memos.length, 1);
      expect(memos[0].text, 'This is a memo.');
      memos.clear();
      memoStore.memos = memos;
      expect(memos.length, 0);
    });

    test(
      'MemoStore.memos should return tags that bound for memos in memo store.',
      () {
        final memoStore = MemoStore();
        final memo = Memo();
        memo.text = 'This is a memo.';
        memoStore.addMemo(memo);
        var tags = memoStore.tags;
        expect(tags.length, 0);
        memo.tags.add('test');
        tags = memoStore.tags;
        expect(tags.length, 1);
        expect(tags[0], 'test');
      },
    );

    test('archiveMemo should move a memo to a new archive', () async {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.lastModified = 1672531200000; // 2023-01-01
      memoStore.addMemo(memo);

      memoStore.onArchiveMemoStoreRequired = (name) async {
        return MemoStore();
      };
      final archiveMemoStore = await memoStore.archiveMemo(memo);

      expect(memoStore.memos.contains(memo), isFalse);
      expect(memo.archiveName!, '2023');
      expect(memoStore.archiveMemoStores['2023'], archiveMemoStore);
      expect(archiveMemoStore.memos.contains(memo), isTrue);
      expect(memoStore.archiveHashes['2023'], archiveMemoStore.hash);
    });

    test('archiveMemo should move a memo to an existing archive', () async {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.lastModified = 1672531200000; // 2023-01-01
      memoStore.addMemo(memo);
      final archive = MemoStore();
      memoStore.archiveMemoStores['2023'] = archive;
      memoStore.archiveHashes['2023'] = archive.hash;

      var callbackCalled = false;
      memoStore.onArchiveMemoStoreRequired = (name) async {
        callbackCalled = true;
        return MemoStore();
      };
      final archiveMemoStore = await memoStore.archiveMemo(memo);

      expect(memoStore.memos.contains(memo), isFalse);
      expect(callbackCalled, isFalse);
      expect(archiveMemoStore.memos.contains(memo), isTrue);
      expect(memoStore.archiveHashes['2023'], archive.hash);
    });

    test('archiveMemo should throw if callback is not set', () {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.lastModified = 1672531200000; // 2023-01-01
      memoStore.addMemo(memo);
      memoStore.archiveHashes['2023'] = '012345678';
      expect(
        () => memoStore.archiveMemo(memo),
        throwsA(isA<CallbackNotSetError>()),
      );
    });

    test('unarchiveMemo should move a memo to a new archive', () async {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.lastModified = 1672531200000; // 2023-01-01
      memoStore.addMemo(memo);

      memoStore.onArchiveMemoStoreRequired = (name) async {
        return MemoStore();
      };
      final archiveMemoStore = await memoStore.archiveMemo(memo);
      await memoStore.unarchiveMemo(memo);

      expect(memoStore.memos.contains(memo), isTrue);
      expect(memoStore.archiveMemoStores['2023'], archiveMemoStore);
      expect(archiveMemoStore.memos.contains(memo), isFalse);
      expect(memoStore.archiveHashes['2023'], archiveMemoStore.hash);
    });

    group('conflicting', () {
      test('should be false when memo store is empty', () {
        expect(MemoStore().conflicting, isFalse);
      });

      test('should be false when no memos are conflicting', () {
        final memoStore = MemoStore();
        memoStore.addMemo(Memo());
        memoStore.addMemo(Memo());
        expect(memoStore.conflicting, isFalse);
      });

      test('should be true when a memo is conflicting', () {
        final memoStore = MemoStore();
        final memo = Memo();
        memo.conflicting = 7;
        memoStore.addMemo(memo);
        expect(memoStore.conflicting, isTrue);
      });

      test('should be true when one of memos is conflicting', () {
        final memoStore = MemoStore();
        memoStore.addMemo(Memo());
        final memo = Memo();
        memo.conflicting = 11;
        memoStore.addMemo(memo);
        memoStore.addMemo(Memo());
        expect(memoStore.conflicting, isTrue);
      });

      test('should become false when conflict of memo is resolved', () {
        final memoStore = MemoStore();
        final memo = Memo();
        memo.conflicting = 7;
        memoStore.addMemo(memo);
        expect(memoStore.conflicting, isTrue);
        memo.conflicting = 0;
        expect(memoStore.conflicting, isFalse);
      });

      test('should become false when conflicting memo is removed', () {
        final memoStore = MemoStore();
        memoStore.addMemo(Memo());
        final memo = Memo();
        memo.conflicting = 7;
        memoStore.addMemo(memo);
        memoStore.removeMemo(memo);
        expect(memoStore.conflicting, isFalse);
      });

      test('should become false when memos are cleared', () {
        final memoStore = MemoStore();
        final memo = Memo();
        memo.conflicting = 7;
        memoStore.addMemo(memo);
        memoStore.clearMemos();
        expect(memoStore.conflicting, isFalse);
      });

      test('should not count conflicting memos in archives', () async {
        final memoStore = MemoStore();
        final memo = Memo();
        memo.lastModified = 1672531200000; // 2023-01-01
        memo.conflicting = 7;
        memoStore.addMemo(memo);
        memoStore.onArchiveMemoStoreRequired = (name) async {
          return MemoStore();
        };
        final archiveMemoStore = await memoStore.archiveMemo(memo);
        expect(memoStore.conflicting, isFalse);
        expect(archiveMemoStore.conflicting, isTrue);

        await memoStore.unarchiveMemo(memo);
        expect(memoStore.conflicting, isTrue);
        expect(archiveMemoStore.conflicting, isFalse);
      });

      test('should be kept in copied memo store', () {
        final memoStore = MemoStore();
        final memo = Memo();
        memo.conflicting = 7;
        memoStore.addMemo(memo);
        final copied = memoStore.copy();
        expect(copied.conflicting, isTrue);
        memo.conflicting = 0;
        expect(memoStore.conflicting, isFalse);
        expect(copied.conflicting, isTrue);
      });
    });
  });
}
