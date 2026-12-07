import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../models/bookmark_model.dart';
import '../auth/shared/internship_detail_screen.dart';
import '../../service/bookmark_service.dart';
import '../../widget/internship_card.dart';

class BookmarkListScreen extends StatefulWidget {
  final BookmarkService bookmarkService;

  const BookmarkListScreen({
    super.key,
    required this.bookmarkService,
  });

  @override
  State<BookmarkListScreen> createState() => _BookmarkListScreenState();
}

class _BookmarkListScreenState extends State<BookmarkListScreen> {
  List<BookmarkModel> _bookmarks = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
  }

  Future<void> _loadBookmarks() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await widget.bookmarkService.fetchBookmarks();
      if (!mounted) return;
      setState(() => _bookmarks = list);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Gagal memuat daftar bookmark.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _removeBookmark(int internshipId) async {
    try {
      await widget.bookmarkService.toggleBookmark(internshipId);
      if (!mounted) return;
      setState(() {
        _bookmarks.removeWhere((b) => b.internshipId == internshipId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dihapus dari Bookmark.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lowongan Tersimpan')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_errorMessage!),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _loadBookmarks,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadBookmarks,
                  child: _bookmarks.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 120),
                            Center(
                              child: Text('Belum ada lowongan yang disimpan.'),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 16, top: 8),
                          itemCount: _bookmarks.length,
                          itemBuilder: (context, index) {
                            final bookmark = _bookmarks[index];
                            final internship = bookmark.internship;
                            if (internship == null) {
                              return const SizedBox.shrink();
                            }

                            return InternshipCard(
                              internship: internship,
                              isBookmarked: true,
                              onTap: () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => InternshipDetailScreen(
                                      internship: internship,
                                      bookmarkService: widget.bookmarkService,
                                      initialBookmarked: true,
                                    ),
                                  ),
                                );
                                if (mounted) _loadBookmarks();
                              },
                              onToggleBookmark: () =>
                                  _removeBookmark(internship.id),
                            );
                          },
                        ),
                ),
    );
  }
}