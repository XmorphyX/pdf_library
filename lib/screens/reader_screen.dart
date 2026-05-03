import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfx/pdfx.dart';
import 'package:provider/provider.dart';
import '../models/book.dart';
import '../providers/library_provider.dart';

class ReaderScreen extends StatefulWidget {
  final Book book;
  const ReaderScreen({super.key, required this.book});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late PdfControllerPinch _pdfController;
  late int _currentPage;
  bool _showControls = true;
  Timer? _controlsTimer;
  Timer? _saveTimer;
  late Future<PdfDocument> _documentFuture;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _currentPage = widget.book.lastPage > 0 ? widget.book.lastPage : 1;
    _documentFuture = PdfDocument.openFile(widget.book.filePath);
    _startControlsTimer();
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _controlsTimer?.cancel();
    _saveTimer?.cancel();
    _pdfController.dispose();
    super.dispose();
  }

  void _startControlsTimer() {
    _controlsTimer?.cancel();
    _controlsTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showControls = false);
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _startControlsTimer();
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        context
            .read<LibraryProvider>()
            .updateLastPage(widget.book.id, page);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          context
              .read<LibraryProvider>()
              .updateLastPage(widget.book.id, _currentPage);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: FutureBuilder<PdfDocument>(
          future: _documentFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                        color: Color(0xFF7B68EE)),
                    SizedBox(height: 16),
                    Text('جاري تحميل الكتاب...',
                        style: TextStyle(color: Colors.white54)),
                  ],
                ),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        color: Colors.red, size: 48),
                    const SizedBox(height: 16),
                    const Text('فشل في فتح الملف',
                        style: TextStyle(color: Colors.white54)),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('العودة'),
                    ),
                  ],
                ),
              );
            }

            final PdfDocument document = snapshot.data!;
            _pdfController = PdfControllerPinch(
              document: Future.value(document),
              initialPage: _currentPage,
            );

            return GestureDetector(
              onTap: _toggleControls,
              child: Stack(
                children: [
                  PdfViewPinch(
                    controller: _pdfController,
                    onPageChanged: _onPageChanged,
                    scrollDirection: Axis.horizontal,
                    builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
                      options: const DefaultBuilderOptions(),
                      documentLoaderBuilder: (_) => const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(
                                color: Color(0xFF7B68EE)),
                            SizedBox(height: 16),
                            Text('جاري تحميل الكتاب...',
                                style: TextStyle(
                                    color: Colors.white54)),
                          ],
                        ),
                      ),
                      errorBuilder: (_, error) => Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.error_outline,
                                color: Colors.red, size: 48),
                            const SizedBox(height: 16),
                            const Text('فشل في فتح الملف',
                                style: TextStyle(
                                    color: Colors.white54)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Top Controls
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 300),
                    top: _showControls ? 0 : -100,
                    left: 0,
                    right: 0,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black87, Colors.transparent],
                        ),
                      ),
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          child: Row(
                            children: [
                              IconButton(
                                icon: const Icon(
                                    Icons.arrow_back_ios_rounded,
                                    color: Colors.white),
                                onPressed: () => Navigator.pop(context),
                              ),
                              Expanded(
                                child: Text(
                                  widget.book.title,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white12,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '$_currentPage / ${widget.book.totalPages}',
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 13),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Bottom Controls
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 300),
                    bottom: _showControls ? 0 : -80,
                    left: 0,
                    right: 0,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.black87, Colors.transparent],
                        ),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: SafeArea(
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.first_page,
                                  color: Colors.white70),
                              onPressed: () =>
                                  _pdfController.jumpToPage(1),
                            ),
                            Expanded(
                              child: Slider(
                                value: _currentPage.toDouble(),
                                min: 1,
                                max: widget.book.totalPages > 0
                                    ? widget.book.totalPages.toDouble()
                                    : 1,
                                activeColor: const Color(0xFF7B68EE),
                                inactiveColor: Colors.white24,
                                onChanged: (value) {
                                  _pdfController
                                      .jumpToPage(value.toInt());
                                },
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.last_page,
                                  color: Colors.white70),
                              onPressed: () => _pdfController
                                  .jumpToPage(widget.book.totalPages),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
