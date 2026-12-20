import 'dart:convert';

import 'package:test/test.dart';
import 'package:tsukimisou/models/memo_store.dart';
import 'package:tsukimisou/models/memo_store_google_drive_saver.dart';
import 'package:tsukimisou/models/memo.dart';

void main() {
  group('MemoStoreGoogleDriveSaver', () {
    test(
        'MemoStoreGoogleDriveSaver should be created from memo store and file name',
        () {
      expect(MemoStoreGoogleDriveSaver(MemoStore(), 'test.json'), isNotNull);
    });

    test('serialize should return a JSON string with version 5', () {
      final memoStore = MemoStore();
      final memo = Memo();
      memo.text = 'This is a test.';
      memo.conflicting = 11;
      memoStore.addMemo(memo);
      memoStore.archiveHashes['test_archive'] = 'testhash';
      final saver = MemoStoreGoogleDriveSaver(memoStore, 'test.json');
      final jsonString = saver.serialize();
      final deserialized = jsonDecode(jsonString);

      expect(deserialized['version'], 5);
      expect(deserialized['memos'][0]['text'], 'This is a test.');
      expect(deserialized['memos'][0]['conflicting'], 11);
      expect(deserialized['archiveHashes']['test_archive'], 'testhash');
    });
  });
}
