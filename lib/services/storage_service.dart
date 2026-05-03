import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/book.dart';

class StorageService {
  static const String _booksKey = 'books_list';
  static const String _favoritesKey = 'favorites_list';
  final SharedPreferences _prefs;

  StorageService(this._prefs);

  List<Book> loadBooks() {
    final String? jsonString = _prefs.getString(_booksKey);
    if (jsonString == null || jsonString.isEmpty) return [];

    try {
      final List<dynamic> jsonList = json.decode(jsonString) as List;
      return jsonList
          .map((e) => Book.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveBooks(List<Book> books) async {
    final String jsonString =
        json.encode(books.map((b) => b.toJson()).toList());
    await _prefs.setString(_booksKey, jsonString);
  }

  Set<String> loadFavorites() {
    final String? jsonString = _prefs.getString(_favoritesKey);
    if (jsonString == null || jsonString.isEmpty) return {};

    try {
      final List<dynamic> jsonList = json.decode(jsonString) as List;
      return jsonList.cast<String>().toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> saveFavorites(Set<String> favorites) async {
    final String jsonString = json.encode(favorites.toList());
    await _prefs.setString(_favoritesKey, jsonString);
  }
}
