import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../models/internship_model.dart';
import '../auth/shared/internship_detail_screen.dart';
import '../../service/bookmark_service.dart';
import '../../service/internship_service.dart';
import '../../widget/internship_card.dart';

class InternshipListScreen extends StatefulWidget {
  final InternshipService internshipService;
  final BookmarkService bookmarkService;

  const InternshipListScreen({
    super.key,
    required this.internshipService,
    required this.bookmarkService,
  });

  @override
  State<InternshipListScreen> createState() => _InternshipListScreenState();
}

class _InternshipListScreenState extends State<InternshipListScreen> {
  final _searchController = TextEditingController();
  final _locationController = TextEditingController();

  String? _selectedCategory;
  List<InternshipModel> _internships = [];
  Set<int> _bookmarkedIds = {};
  bool _isLoading = true;
  String? _errorMessage;

  static const List<String> _categories = [
    'IT & Software',
    'Marketing',
    'Design',
    'Finance',
    'Administrasi',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        widget.internshipService.fetchInternships(
          search: _searchController.text,
          location: _locationController.text,
          category: _selectedCategory,
        ),
        widget.bookmarkService.fetchBookmarks(),
      ]);

      final internships = results[0] as List<InternshipModel>;
      final bookmarks = results[1] as List;
      final ids = <int>{};
      for (final b in bookmarks) {
        ids.add((b.internshipId as num).toInt());
      }

      if (!mounted) return;
      setState(() {
        _internships = internships;
        _bookmarkedIds = ids;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Gagal memuat daftar lowongan.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleToggleBookmark(InternshipModel item) async {
    try {
      final isNowBookmarked =
          await widget.bookmarkService.toggleBookmark(item.id);
      if (!mounted) return;
      setState(() {
        if (isNowBookmarked) {
          _bookmarkedIds.add(item.id);
        } else {
          _bookmarkedIds.remove(item.id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isNowBookmarked
                ? 'Disimpan ke Bookmark.'
                : 'Dihapus dari Bookmark.',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _resetFilters() {
    _searchController.clear();
    _locationController.clear();
    setState(() => _selectedCategory = null);
    _loadData();
  }

  Future<void> _openDetail(InternshipModel item) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => InternshipDetailScreen(
          internship: item,
          bookmarkService: widget.bookmarkService,
          initialBookmarked: _bookmarkedIds.contains(item.id),
          onBookmarkChanged: (bookmarked) {
            if (!mounted) return;
            setState(() {
              if (bookmarked) {
                _bookmarkedIds.add(item.id);
              } else {
                _bookmarkedIds.remove(item.id);
              }
            });
          },
        ),
      ),
    );
    if (mounted) _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final hasActiveFilter = _searchController.text.trim().isNotEmpty ||
        _locationController.text.trim().isNotEmpty ||
        _selectedCategory != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cari Lowongan Magang'),
        actions: [
          if (hasActiveFilter)
            IconButton(
              onPressed: _resetFilters,
              icon: const Icon(Icons.filter_alt_off),
              tooltip: 'Reset filter',
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _loadData(),
                  decoration: InputDecoration(
                    hintText: 'Cari posisi atau nama perusahaan...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: _loadData,
                    ),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _locationController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _loadData(),
                        decoration: const InputDecoration(
                          hintText: 'Lokasi (cth: Medan)',
                          prefixIcon: Icon(Icons.location_on_outlined),
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        value: _selectedCategory,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          hintText: 'Kategori',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Semua Kategori'),
                          ),
                          ..._categories.map(
                            (cat) => DropdownMenuItem<String?>(
                              value: cat,
                              child: Text(
                                cat,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() => _selectedCategory = value);
                          _loadData();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_errorMessage!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _loadData,
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadData,
                        child: _internships.isEmpty
                            ? ListView(
                                children: const [
                                  SizedBox(height: 100),
                                  Center(
                                    child: Text(
                                      'Lowongan magang tidak ditemukan.',
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.only(bottom: 16),
                                itemCount: _internships.length,
                                itemBuilder: (context, index) {
                                  final item = _internships[index];
                                  return InternshipCard(
                                    internship: item,
                                    isBookmarked:
                                        _bookmarkedIds.contains(item.id),
                                    onTap: () => _openDetail(item),
                                    onToggleBookmark: () =>
                                        _handleToggleBookmark(item),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}