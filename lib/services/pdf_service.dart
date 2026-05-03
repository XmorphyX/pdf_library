import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:uuid/uuid.dart';
import '../models/book.dart';

class PdfService {
  final Uuid _uuid = const Uuid();

  Future<Book?> pickAndImportPdf() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) return null;
    final String? originalPath = result.files.first.path;
    if (originalPath == null) return null;

    final String savedPath = await _copyPdfToAppStorage(originalPath);
    final String bookTitle = p.basenameWithoutExtension(savedPath);

    PdfDocument? document;
    String? thumbnailPath;
    int totalPages = 0;

    try {
      document = await PdfDocument.openFile(savedPath);
      totalPages = document.pagesCount;
      thumbnailPath = await _generateThumbnail(savedPath, document);
    } catch (e) {
      // إذا فشل الفتح نضيف الكتاب بدون غلاف
    } finally {
      await document?.close();
    }

    return Book(
      id: _uuid.v4(),
      title: bookTitle,
      filePath: savedPath,
      thumbnailPath: thumbnailPath,
      lastPage: 0,
      totalPages: totalPages,
      addedAt: DateTime.now(),
    );
  }

  Future<String> _copyPdfToAppStorage(String originalPath) async {
    final Directory appDir = await getApplicationDocumentsDirectory();
    final Directory pdfDir = Directory('${appDir.path}/pdfs');

    if (!pdfDir.existsSync()) {
      pdfDir.createSync(recursive: true);
    }

    final String fileName = p.basename(originalPath);
    final String destPath = '${pdfDir.path}/$fileName';

    if (!File(destPath).existsSync()) {
      await File(originalPath).copy(destPath);
    }

    return destPath;
  }

  Future<String?> _generateThumbnail(
      String filePath, PdfDocument document) async {
    try {
      final PdfPage page = await document.getPage(1);
      final PdfPageImage? pageImage = await page.render(
        width: page.width * 2,
        height: page.height * 2,
        format: PdfPageImageFormat.jpeg,
        backgroundColor: '#ffffff',
      );
      await page.close();

      if (pageImage == null) return null;

      final Directory appDir = await getApplicationDocumentsDirectory();
      final Directory thumbDir = Directory('${appDir.path}/thumbnails');
      if (!thumbDir.existsSync()) {
        thumbDir.createSync(recursive: true);
      }

      final String thumbName =
          '${p.basenameWithoutExtension(filePath)}_thumb.jpg';
      final File thumbFile = File('${thumbDir.path}/$thumbName');
      await thumbFile.writeAsBytes(pageImage.bytes);

      return thumbFile.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteThumbnail(String? thumbnailPath) async {
    if (thumbnailPath == null) return;
    final File file = File(thumbnailPath);
    if (file.existsSync()) await file.delete();
  }

  Future<void> deletePdfFile(String filePath) async {
    final File file = File(filePath);
    if (file.existsSync()) await file.delete();
  }
}