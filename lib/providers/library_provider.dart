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
  String _searchQuery = '';
  String _sortBy = 'recent'; // 'recent', 'title', 'progress'
  Set<String> _favorites = {};

  LibraryProvider(SharedPreferences prefs)
      : _storage = StorageService(prefs) {
    _loadBooks();
    _loadFavorites();
  }

  List<Book> get books => _getFilteredAndSortedBooks();
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get sortBy => _sortBy;
  Set<String> get favorites => Set.unmodifiable(_favorites);

  Book? get lastReadBook {
    if (_books.isEmpty) return null;
    final List<Book> withProgress =
        _books.where((b) => b.lastPage > 0).toList()
          ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
    if (withProgress.isNotEmpty) return withProgress.first;
    return _books.reduce(
        (a, b) => a.addedAt.isAfter(b.addedAt) ? a : b);
  }

  List<Book> _getFilteredAndSortedBooks() {
    List<Book> result = List.from(_books);

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      result = result
          .where((b) => b.title.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }

    // Apply sorting
    switch (_sortBy) {
      case 'title':
        result.sort((a, b) => a.title.compareTo(b.title));
        break;
      case 'progress':
        result.sort((a, b) {
          double progressA = a.totalPages > 0 ? a.lastPage / a.totalPages : 0;
          double progressB = b.totalPages > 0 ? b.lastPage / b.totalPages : 0;
          return progressB.compareTo(progressA); // Descending
        });
        break;
      case 'recent':
      default:
        result.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    }

    return result;
  }

  void _loadBooks() {
    _books = _storage.loadBooks();
    notifyListeners();
  }

  void _loadFavorites() {
    _favorites = _storage.loadFavorites();
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSortBy(String sortType) {
    _sortBy = sortType;
    notifyListeners();
  }

  Future<void> toggleFavorite(String bookId) async {
    if (_favorites.contains(bookId)) {
      _favorites.remove(bookId);
    } else {
      _favorites.add(bookId);
    }
    await _storage.saveFavorites(_favorites);
    notifyListeners();
  }

  bool isFavorite(String bookId) => _favorites.contains(bookId);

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
    _favorites.remove(bookId);
    await _storage.saveBooks(_books);
    await _storage.saveFavorites(_favorites);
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
