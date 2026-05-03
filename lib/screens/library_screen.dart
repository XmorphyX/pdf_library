import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/book.dart';
import '../providers/library_provider.dart';
import '../widgets/book_card.dart';
import 'reader_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LibraryProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('مكتبتي 📚'),
        actions: [
          if (provider.books.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${provider.books.length} كتاب',
                  style: const TextStyle(
                      color: Colors.white54, fontSize: 14),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (value) =>
                  provider.setSearchQuery(value),
              decoration: InputDecoration(
                hintText: 'ابحث عن كتاب...',
                hintStyle: const TextStyle(color: Colors.white38),
                prefixIcon: const Icon(Icons.search,
                    color: Colors.white54),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            color: Colors.white54),
                        onPressed: () {
                          _searchController.clear();
                          provider.setSearchQuery('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: Colors.white24),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: Colors.white24),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: Color(0xFF7B68EE)),
                ),
              ),
            ),
          ),
          // Sort Options
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildSortButton('الأحدث', 'recent', provider),
                const SizedBox(width: 8),
                _buildSortButton('الاسم', 'title', provider),
                const SizedBox(width: 8),
                _buildSortButton('التقدم', 'progress', provider),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Books Grid
          Expanded(
            child: provider.books.isEmpty
                ? _buildEmptyState(context, provider)
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.62,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                    ),
                    itemCount: provider.books.length,
                    itemBuilder: (ctx, index) {
                      final Book book = provider.books[index];
                      final isFav = provider.isFavorite(book.id);
                      return BookCard(
                        book: book,
                        isFavorite: isFav,
                        onTap: () => _openBook(context, book),
                        onDelete: () =>
                            provider.removeBook(book.id),
                        onFavorite: () =>
                            provider.toggleFavorite(book.id),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: provider.isLoading
            ? null
            : () => _addBook(context, provider),
        icon: provider.isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2),
              )
            : const Icon(Icons.add),
        label: Text(
            provider.isLoading ? 'جاري الاستيراد...' : 'إضافة كتاب'),
      ),
    );
  }

  Widget _buildSortButton(String label, String value, LibraryProvider provider) {
    final isActive = provider.sortBy == value;
    return OutlinedButton(
      onPressed: () => provider.setSortBy(value),
      style: OutlinedButton.styleFrom(
        side: BorderSide(
          color: isActive
              ? const Color(0xFF7B68EE)
              : Colors.white24,
        ),
        backgroundColor:
            isActive ? const Color(0x4D7B68EE) : Colors.transparent,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isActive ? const Color(0xFF7B68EE) : Colors.white54,
        ),
      ),
    );
  }

  Widget _buildEmptyState(
      BuildContext context, LibraryProvider provider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.library_books_outlined,
              size: 100, color: Colors.white12),
          const SizedBox(height: 24),
          const Text('مكتبتك فارغة',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white60)),
          const SizedBox(height: 8),
          const Text(
            'اضغط على الزر أدناه لإضافة\nأول كتاب PDF إلى مكتبتك',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white38, fontSize: 15),
          ),
          const SizedBox(height: 40),
          ElevatedButton.icon(
            onPressed: () => _addBook(context, provider),
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('إضافة كتاب PDF'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7B68EE),
              padding: const EdgeInsets.symmetric(
                  horizontal: 32, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addBook(
      BuildContext context, LibraryProvider provider) async {
    await provider.addBook();
    if (context.mounted && provider.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.error!),
          backgroundColor: Colors.orange.shade700,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
      provider.clearError();
    }
  }

  void _openBook(BuildContext context, Book book) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReaderScreen(book: book)),
    );
  }
}
