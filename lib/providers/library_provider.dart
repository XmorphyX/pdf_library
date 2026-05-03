import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/book.dart';
import '../services/pdf_service.dart';
import '../services/storage_service.dart';

class LibraryProvider extends ChangeNotifier {
  final StorageService _storage;
  final PdfService _pdfService = PdfService();

  List<Book> _books = [];
  bool _isLoading = false;
  String? _error;

  LibraryProvider(SharedPreferences prefs)
      : _storage = StorageService(prefs) {
    _loadBooks();
  }

  List<Book> get books => List.unmodifiable(_books);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Book? get lastReadBook {
    if (_books.isEmpty) return null;
    final List<Book> withProgress =
        _books.where((b) => b.lastPage > 0).toList()
          ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    if (withProgress.isNotEmpty) return withProgress.first;
    return _books.reduce(
        (a, b) => a.addedAt.isAfter(b.addedAt) ? a : b);
  }

  void _loadBooks() {
    _books = _storage.loadBooks();
    notifyListeners();
  }

  Future<void> addBook() async {
    _setLoading(true);
    _error = null;

    try {
      final Book? newBook = await _pdfService.pickAndImportPdf();

      if (newBook != null) {
        final bool alreadyExists =
            _books.any((b) => b.filePath == newBook.filePath);
        if (alreadyExists) {
          _error = 'هذا الكتاب موجود مسبقاً في المكتبة';
        } else {
          _books.insert(0, newBook);
          await _storage.saveBooks(_books);
        }
      }
    } catch (e) {
      _error = 'فشل في استيراد الملف: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<void> removeBook(String bookId) async {
    final Book book = _books.firstWhere((b) => b.id == bookId);
    await _pdfService.deleteThumbnail(book.thumbnailPath);
    _books.removeWhere((b) => b.id == bookId);
    await _storage.saveBooks(_books);
    notifyListeners();
  }

  Future<void> updateLastPage(String bookId, int page) async {
    final int index = _books.indexWhere((b) => b.id == bookId);
    if (index == -1) return;
    _books[index] = _books[index].copyWith(lastPage: page);
    await _storage.saveBooks(_books);
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}