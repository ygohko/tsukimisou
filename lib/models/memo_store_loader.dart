/*
 * Copyright (c) 2022, 2025, 2026 Yasuaki Gohko
 *
 * Permission is hereby granted, free of charge, to any person obtaining a
 * copy of this software and associated documentation files (the "Software"),
 * to deal in the Software without restriction, including without limitation
 * the rights to use, copy, modify, merge, publish, distribute, sublicense,
 * and/or sell copies of the Software, and to permit persons to whom the
 * Software is furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in
 * all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL
 * THE ABOVE LISTED COPYRIGHT HOLDER(S) BE LIABLE FOR ANY CLAIM, DAMAGES OR
 * OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE,
 * ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
 * DEALINGS IN THE SOFTWARE.
 */

import "dart:convert";

import 'memo.dart';
import 'memo_store.dart';
import '../extensions.dart';

class MemoStoreLoader {
  final MemoStore _memoStore;

  /// Creates a memo store loader base.
  MemoStoreLoader(this._memoStore);

  /// Deserializes memo store.
  void deserialize(String serialized) {
    final decoded = jsonDecode(serialized);
    final version = decoded['version'];
    if (version > 5) {
      throw FileNotCompatibleException('File not compatible.');
    }

    _memoStore.clearMemos();
    _memoStore.lastMerged = decoded['lastMerged'];
    _memoStore.removedMemoIds = _deserializeStringList(
      decoded['removedMemoIds'],
    );
    for (final deserializedMemo in decoded['memos']) {
      _memoStore.addMemo(_deserializeMemo(deserializedMemo, version));
    }

    if (version >= 4) {
      _memoStore.archiveHashes = _deserializeArchiveHashes(
        decoded['archiveHashes'],
      );
    } else {
      _memoStore.archiveHashes.clear();
    }
  }

  Memo _deserializeMemo(Map deserializedMemo, int version) {
    final memo = Memo();
    memo.id = deserializedMemo['id'];
    memo.text = deserializedMemo['text'];
    memo.setTags(_deserializeStringList(deserializedMemo['tags']));
    if (version >= 3) {
      memo.name = deserializedMemo['name'];
      memo.viewingMode = deserializedMemo['viewingMode'];
    } else {
      final lastModified = DateTime.fromMillisecondsSinceEpoch(
        memo.lastModified,
      );
      memo.name = lastModified.toDetailedString();
      memo.viewingMode = 'Plain';
    }
    memo.lastModified = deserializedMemo['lastModified'];
    memo.revision = deserializedMemo['revision'];
    memo.lastMergedRevision = deserializedMemo['lastMergedRevision'];
    if (version >= 2) {
      memo.beforeModifiedHash = deserializedMemo['beforeModifiedHash'];
    }
    memo.conflicting = version >= 5 ? deserializedMemo['conflicting'] : 0;

    return memo;
  }

  List<String> _deserializeStringList(Iterable values) {
    final result = <String>[];
    for (final value in values) {
      if (value is String) {
        result.add(value);
      }
    }

    return result;
  }

  Map<String, String> _deserializeArchiveHashes(
    Map? deserializedArchiveHashes,
  ) {
    final archiveHashes = <String, String>{};
    if (deserializedArchiveHashes != null) {
      deserializedArchiveHashes.forEach((key, value) {
        if (key is String && value is String) {
          archiveHashes[key] = value;
        }
      });
    }

    return archiveHashes;
  }
}

class FileNotCompatibleException implements Exception {
  final String message;

  FileNotCompatibleException(this.message);
}
