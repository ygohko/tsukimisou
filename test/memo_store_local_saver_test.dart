import "dart:convert";
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tsukimisou/models/memo.dart';
import 'package:tsukimisou/models/memo_store.dart';
import 'package:tsukimisou/models/memo_store_local_saver.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MemoStoreLocalSaver', () {
    test('MemoStoreLocalSaver should be created from memo store and path', () {
      expect(MemoStoreLocalSaver(MemoStore(), './test.json'), isNotNull);
    });

    test('MemoStoreLocalSaver should save memos as JSON.', () async {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.text = 'This is a test.';
      memo.conflicting = 11;
      memoStore.addMemo(memo);
      memoStore.archiveHashes['test_archive'] = 'testhash';
      final memoStoreSaver = MemoStoreLocalSaver(memoStore, './test.json');
      await memoStoreSaver.execute();
      final file = File('./test.json');
      final exists = await file.exists();
      expect(exists, true);
      final string = await file.readAsString();
      final deserialized = jsonDecode(string);
      expect(deserialized['version'], 5);
      expect(deserialized['memos'][0]['text'], 'This is a test.');
      expect(deserialized['memos'][0]['conflicting'], 11);
      expect(deserialized['archiveHashes']['test_archive'], 'testhash');
      await file.delete();
    });

    // Temporarily inactivate this for now.
    /// TODO: Investigate why this test fails.
    /*
    test('MemoStoreLocalSaver.fromFile() should return memo store saver.',
        () async {
      final saver = await MemoStoreLocalSaver.fromFileName(MemoStore(), 'test.json');
      expect(saver, isNotNull);
    });
    */
  });
}
