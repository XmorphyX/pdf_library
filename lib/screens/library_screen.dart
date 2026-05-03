import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/book.dart';
import '../providers/library_provider.dart';
import '../widgets/book_card.dart';
import 'reader_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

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
      body: provider.books.isEmpty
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
                return BookCard(
                  book: book,
                  onTap: () => _openBook(context, book),
                  onDelete: () => provider.removeBook(book.id),
                );
              },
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