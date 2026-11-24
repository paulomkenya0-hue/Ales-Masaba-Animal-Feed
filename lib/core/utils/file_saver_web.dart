import 'dart:typed_data';
import 'package:printing/printing.dart';

Future<String> savePdfFile(Uint8List bytes, String fileName) async {
  await Printing.sharePdf(bytes: bytes, filename: fileName);
  return 'Risiti imepakuliwa kwenye kivinjari';
}

Future<Uint8List?> loadFileBytes(String path) async {
  return null;
}
