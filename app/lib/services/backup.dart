// Backup = one JSON file with the categories and the expenses (no photos), sent where the user wants it with the
// phone's Share sheet (Google Drive, iCloud, email...). Restore = choose that file again: it REPLACES the data.
// The app has no server: this is how the user moves to a new phone (cloud backup = premium, later).
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/db.dart';

class Backup {
  static Future<void> export() async {
    final data = await Db.exportAll();
    final name = 'BudgetControle-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.json';
    final f = File(p.join((await getTemporaryDirectory()).path, name));
    await f.writeAsString(jsonEncode(data));
    await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'application/json')], subject: name));
  }

  /// null = cancelled; false = not a BudgetControle file; true = restored
  static Future<bool?> pickAndRestore(Future<bool> Function() confirm) async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty) return null;
    final Map<String, Object?> data;
    try {
      data = jsonDecode(await files.first.xFile.readAsString()) as Map<String, Object?>;
    } catch (_) {
      return false;
    }
    if (data['app'] != 'BudgetControle' || data['categories'] is! List || data['expenses'] is! List) return false;
    if (!await confirm()) return null;
    await Db.importAll(data);
    return true;
  }
}
