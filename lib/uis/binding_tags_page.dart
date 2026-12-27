/*
 * Copyright (c) 2022 Yasuaki Gohko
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

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'common_uis.dart';
import '../extensions.dart';
import '../gen_l10n/app_localizations.dart';
import '../models/memo.dart';
import '../models/memo_store.dart';
import '../models/memo_store_local_saver.dart';

class BindingTagsPage extends StatefulWidget {
  final Memo memo;
  final List<String> additionalTags;
  final Map<String, double> tagScores;
  final bool updatesLastModified;
  final bool fullScreen;

  /// Creates a binding tags page.
  const BindingTagsPage({
    super.key,
    required this.memo,
    required this.additionalTags,
    required this.tagScores,
    this.updatesLastModified = true,
    this.fullScreen = true,
  });

  @override
  State<BindingTagsPage> createState() => _BindingTagsPageState();
}

class _BindingTagsPageState extends State<BindingTagsPage> {
  List<String> _candidateTags = [];
  List<String> _boundTags = [];
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _candidateTags = [...widget.memo.tags];
    final tags = [...widget.additionalTags];
    tags.sortByScores(widget.tagScores);
    for (final tag in tags) {
      if (!_candidateTags.contains(tag)) {
        _candidateTags.add(tag);
      }
    }
    _boundTags = [...widget.memo.tags];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final listCount = _candidateTags.length + 1;
    final itemCount = listCount * 2;
    final size = MediaQuery.sizeOf(context);
    var fullScreen = widget.fullScreen;
    if (!hasLargeScreen(context)) {
      fullScreen = true;
    }
    final width = fullScreen ? size.width : MemoDialogsSize.width;
    final height = fullScreen ? size.height : MemoDialogsSize.height;
    return PopScope(
      onPopInvokedWithResult: _apply,
      child: ScaffoldMessenger(
        key: _scaffoldMessengerKey,
        child: SizedBox(
          width: width,
          height: height,
          child: Scaffold(
            primary: fullScreen,
            appBar: AppBar(
              title: Text(localizations.bindTags),
              primary: fullScreen,
            ),
            body: ListView.builder(
              itemCount: itemCount,
              itemBuilder: (context, i) {
                if (i.isOdd) {
                  return const Divider();
                }

                final index = i ~/ 2;
                if (index == listCount - 1) {
                  return ListTile(
                    title: Text(localizations.addANewTag),
                    onTap: _addTag,
                  );
                }
                final tag = _candidateTags[index];
                final bound = _boundTags.contains(tag);
                return ListTile(
                  title: Text(tag),
                  trailing: Icon(
                    bound ? Icons.check_circle : Icons.check_circle_outline,
                    color: bound ? TsukimisouColors.scheme.primary : null,
                  ),
                  onTap: () {
                    if (bound) {
                      _unbindTag(tag);
                    } else {
                      _bindTag(tag);
                    }
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addTag() async {
    final localizations = AppLocalizations.of(context)!;
    _controller.text = '';
    final tag = await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(localizations.addANewTagTitle),
          content: TextField(
            controller: _controller,
            decoration: InputDecoration(
              hintText: localizations.enterATagName,
              border: const OutlineInputBorder(),
            ),
            autofocus: true,
            onSubmitted: (text) {
              Navigator.of(context).pop(_controller.text);
            },
          ),
          actions: [
            TextButton(
              child: Text(localizations.cancel),
              onPressed: () {
                Navigator.of(context).pop(null);
              },
            ),
            TextButton(
              child: Text(localizations.ok),
              onPressed: () {
                Navigator.of(context).pop(_controller.text);
              },
            ),
          ],
        );
      },
    );
    if (tag != null) {
      var added = false;
      late String snackBarText;
      if (tag != '') {
        snackBarText = localizations.thatTagAlreadyExists;
        setState(() {
          if (tag != null) {
            if (!_candidateTags.contains(tag)) {
              _candidateTags.add(tag);
              added = true;
            }
            if (!_boundTags.contains(tag)) {
              _boundTags.add(tag);
            }
          }
        });
      } else {
        snackBarText = localizations.canNotAddUnnamedTag;
      }
      if (!added) {
        final snackBar = SnackBar(
          content: Text(
            snackBarText,
            style: TextStyle(color: TsukimisouColors.scheme.onSecondary),
          ),
          backgroundColor: TsukimisouColors.scheme.secondary,
        );
        _scaffoldMessengerKey.currentState!.showSnackBar(snackBar);
      }
    }
  }

  Future<void> _apply(bool didPop, Object? result) async {
    final localizations = AppLocalizations.of(context)!;
    final memoStore = Provider.of<MemoStore>(context, listen: false);
    var applyingNeeded = false;
    if (widget.memo.tags.length != _boundTags.length) {
      applyingNeeded = true;
    } else {
      for (final tag in _boundTags) {
        if (!widget.memo.tags.contains(tag)) {
          applyingNeeded = true;
          break;
        }
      }
    }
    if (!applyingNeeded) {
      return;
    }
    widget.memo.beginModification();
    widget.memo.setTags([
      ..._boundTags,
    ], updatesLastModified: widget.updatesLastModified);
    memoStore.markAsChanged();
    final memoStoreSaver = await MemoStoreLocalSaver.fromFileName(
      memoStore,
      'MemoStore.json',
    );
    try {
      memoStoreSaver.execute();
    } on IOException {
      if (mounted) {
        // Save error
        await showErrorDialog(
          context,
          localizations.savingWasFailed,
          localizations.couldNotSaveMemoStoreToLocalStorage,
          localizations.ok,
        );
      }
    }
  }

  void _bindTag(String tag) {
    setState(() {
      _boundTags.add(tag);
    });
  }

  void _unbindTag(String tag) {
    setState(() {
      _boundTags.remove(tag);
    });
  }
}
