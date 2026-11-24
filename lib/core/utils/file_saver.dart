import 'dart:typed_data';
import 'file_saver_stub.dart'
    if (dart.library.io) 'file_saver_io.dart'
    if (dart.library.html) 'file_saver_web.dart'
    if (dart.library.js_interop) 'file_saver_web.dart';

Future<String> platformSavePdf(Uint8List bytes, String fileName) =>
    savePdfFile(bytes, fileName);

Future<Uint8List?> platformLoadFileBytes(String path) =>
    loadFileBytes(path);
