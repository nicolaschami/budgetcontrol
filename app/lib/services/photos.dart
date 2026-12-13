// Receipt photos: taken with the camera (or chosen in the gallery), made smaller (max 1600 px, JPEG 70 % = about
// 200-400 KB) and COPIED into the app's private folder "receipts" (owner: keep the receipt to review it later).
// Old photos are removed following Settings > Keep photos (the expense itself stays).
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/app_state.dart';
import '../data/db.dart';

class Photos {
  static Future<Directory> folder() async {
    final d = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'receipts'));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// opens the camera / gallery; returns the file name kept in the app folder (null = cancelled)
  static Future<String?> take({required bool camera}) async {
    final x = await ImagePicker().pickImage(source: camera ? ImageSource.camera : ImageSource.gallery, maxWidth: 1600, maxHeight: 2400, imageQuality: 70);
    if (x == null) return null;
    final name = 'r${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(x.path).copy(p.join((await folder()).path, name));
    return name;
  }

  static Future<File> file(String name) async => File(p.join((await folder()).path, name));

  static Future<void> remove(String? name) async {
    if (name == null) return;
    final f = await file(name);
    if (await f.exists()) await f.delete();
  }

  /// total size of the photos (Settings "Space used")
  static Future<int> bytes() async {
    var n = 0;
    await for (final f in (await folder()).list()) {
      if (f is File) n += await f.length();
    }
    return n;
  }

  /// removes the photos older than the "Keep photos" setting (run at start)
  static Future<void> clean() async {
    final keep = AppState.i.keepPhotosMonths;
    if (keep < 0) return; // always
    final now = DateTime.now();
    final before = keep == 0 ? now.add(const Duration(days: 1)) : DateTime(now.year, now.month - keep, now.day);
    for (final e in await Db.withPhotoBefore(before)) {
      await remove(e.photo);
      await Db.clearPhoto(e.id!);
    }
  }
}
