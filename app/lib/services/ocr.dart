// Reading the receipt photo ON THE PHONE (Google ML Kit, no internet, free). ML Kit gives text lines with their
// position; a receipt row ("TOTAL ........ 23,45") often comes back as 2 separate lines (left word, right amount), so
// the lines are put back together into PHYSICAL ROWS by their height on the photo, left to right. Then the rows go
// to parseReceipt (logic/receipt_parser.dart) which finds the total, the store and the date.
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../logic/receipt_parser.dart';

Future<ReceiptResult> readReceipt(String photoPath) async {
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final text = await recognizer.processImage(InputImage.fromFilePath(photoPath));
    final lines = [for (final b in text.blocks) ...b.lines]..sort((a, b) => a.boundingBox.center.dy.compareTo(b.boundingBox.center.dy));
    final rows = <List<TextLine>>[];
    for (final l in lines) {
      // same row = the centre of this line is within half a line height of the row's first line
      final row = rows.isEmpty ? null : rows.last;
      if (row != null && (l.boundingBox.center.dy - row.first.boundingBox.center.dy).abs() < row.first.boundingBox.height * 0.6) {
        row.add(l);
      } else {
        rows.add([l]);
      }
    }
    final texts = [
      for (final r in rows) (r..sort((a, b) => a.boundingBox.left.compareTo(b.boundingBox.left))).map((l) => l.text).join(' ')
    ];
    return parseReceipt(texts);
  } finally {
    await recognizer.close();
  }
}
