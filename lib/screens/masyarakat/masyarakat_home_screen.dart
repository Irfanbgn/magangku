import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/internship_model.dart';
import '../../models/user_model.dart';
import '../../service/bookmark_service.dart';
import '../../service/internship_service.dart';

class MasyarakatHomeScreen extends StatefulWidget {
  final UserModel user;
  final InternshipService internshipService;
  final BookmarkService bookmarkService;
  final VoidCallback onLogout;

  const MasyarakatHomeScreen({
    super.key,
    required this.user,
    required this.internshipService,
    required this.bookmarkService,
    required this.onLogout,
  });

  @override
  State<MasyarakatHomeScreen> createState() => _MasyarakatHomeScreenState();
}

class _MasyarakatHomeScreenState extends State<MasyarakatHomeScreen> {
  static const Color _burgundyDark = Color(0xFF430C22);
  static const Color _burgundyPrimary = Color(0xFF5E122E);
  static const Color _purpleDeep = Color(0xFF2A0E3B);
  static const Color _softBg = Color(0xFFF7F1F5);
  static const Color _borderSoft = Color(0xFFE7D6DF);

  final TextEditingController _searchController = TextEditingController();

  List<InternshipModel> _internships = [];
  Set<int> _bookmarkedIds = {};
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  bool _onlyBookmarked = false;
  String _selectedCategory = 'Semua';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final internships = await widget.internshipService.fetchInternships();
      final bookmarks = await widget.bookmarkService.fetchBookmarks();

      final ids = <int>{};
      for (final item in bookmarks) {
        if (item is InternshipModel) {
          ids.add(item.id);
        } else {
          try {
            ids.add((item as dynamic).internshipId as int);
          } catch (_) {
            try {
              ids.add((item as dynamic).id as int);
            } catch (_) {}
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _internships = internships;
        _bookmarkedIds = ids;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat daftar lowongan magang.';
        _isLoading = false;
      });
    }
  }

  Future<void> _handleToggleBookmark(InternshipModel item) async {
    final wasBookmarked = _bookmarkedIds.contains(item.id);

    setState(() {
      if (wasBookmarked) {
        _bookmarkedIds.remove(item.id);
      } else {
        _bookmarkedIds.add(item.id);
      }
    });

    try {
      await widget.bookmarkService.toggleBookmark(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasBookmarked
                ? 'Dihapus dari lowongan tersimpan'
                : 'Disimpan ke lowongan favorit',
          ),
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (wasBookmarked) {
          _bookmarkedIds.add(item.id);
        } else {
          _bookmarkedIds.remove(item.id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memperbarui bookmark.')),
      );
    }
  }

  Future<void> _handleApply(InternshipModel item) async {
    final type = item.applyType.trim().toLowerCase();
    final target = item.applyTarget.trim();

    if (target.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tujuan lamaran belum tersedia.')),
      );
      return;
    }

    Uri? uri;

    if (type == 'whatsapp' || type == 'wa') {
      var phone = target.replaceAll(RegExp(r'[^0-9]'), '');
      if (phone.startsWith('0')) {
        phone = '62${phone.substring(1)}';
      }
      final message = Uri.encodeComponent(
        'Halo ${item.companyName}, saya tertarik melamar posisi ${item.position} yang saya temukan di aplikasi MagangKu.',
      );
      uri = Uri.parse('https://wa.me/$phone?text=$message');
    } else if (type == 'email') {
      final subject = Uri.encodeComponent(
        'Lamaran Magang - ${item.position} (${widget.user.name})',
      );
      uri = Uri(
        scheme: 'mailto',
        path: target,
        queryParameters: {
          'subject': subject,
        },
      );
    } else {
      final normalizedUrl =
          target.startsWith('http://') || target.startsWith('https://')
              ? target
              : 'https://$target';
      uri = Uri.tryParse(normalizedUrl);
    }

    if (uri == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Format tautan lamaran tidak valid.')),
      );
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tidak dapat membuka tujuan: $target')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuka aplikasi untuk: $target')),
      );
    }
  }

  List<String> get _categories {
    final set = <String>{'Semua'};
    for (final item in _internships) {
      final cat = item.category.trim();
      if (cat.isNotEmpty) set.add(cat);
    }
    return set.toList();
  }

  List<InternshipModel> get _filteredInternships {
    return _internships.where((item) {
      if (_onlyBookmarked && !_bookmarkedIds.contains(item.id)) {
        return false;
      }
      if (_selectedCategory != 'Semua' &&
          item.category.trim().toLowerCase() !=
              _selectedCategory.toLowerCase()) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesPos = item.position.toLowerCase().contains(q);
        final matchesComp = item.companyName.toLowerCase().contains(q);
        final matchesLoc = item.location.toLowerCase().contains(q);
        if (!matchesPos && !matchesComp && !matchesLoc) return false;
      }
      return true;
    }).toList();
  }

  void _openInternshipDetail(InternshipModel item) {
    final isBookmarked = _bookmarkedIds.contains(item.id);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.68,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: ListView(
                controller: scrollController,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD6C2CC),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.position,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: _purpleDeep,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.companyName} • ${item.location}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: _burgundyPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _handleToggleBookmark(item);
                        },
                        icon: Icon(
                          isBookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: _burgundyPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _InfoBadge(
                        label: item.status.toUpperCase(),
                        bgColor: item.status.toUpperCase() == 'OPEN'
                            ? const Color(0xFFE7F6EC)
                            : const Color(0xFFFDE8EE),
                        textColor: item.status.toUpperCase() == 'OPEN'
                            ? const Color(0xFF1B6E3A)
                            : _burgundyPrimary,
                      ),
                      if (item.category.isNotEmpty)
                        _InfoBadge(
                          label: item.category,
                          bgColor: const Color(0xFFF3E8F8),
                          textColor: _purpleDeep,
                        ),
                      _InfoBadge(
                        label: 'Apply: ${item.applyType.toUpperCase()}',
                        bgColor: const Color(0xFFF9EBF0),
                        textColor: _burgundyDark,
                      ),
                      if (item.deadline != null && item.deadline!.isNotEmpty)
                        _InfoBadge(
                          label: 'Deadline: ${item.deadline}',
                          bgColor: const Color(0xFFFFF4E5),
                          textColor: const Color(0xFF8A4B08),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Deskripsi Pekerjaan',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: _purpleDeep,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.description.isEmpty
                        ? 'Tidak ada deskripsi tambahan.'
                        : item.description,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Color(0xFF3A2E35),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Kualifikasi / Persyaratan',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: _purpleDeep,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.requirements.isEmpty
                        ? 'Tidak ada persyaratan khusus.'
                        : item.requirements,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: Color(0xFF3A2E35),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _handleApply(item);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _burgundyPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text(
                      'Lamar Sekarang',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTopBurgundyHeader() {
    final openCount = _internships
        .where((e) => e.status.toUpperCase() == 'OPEN')
        .length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_burgundyDark, _burgundyPrimary, _purpleDeep],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.work_outline_rounded,
                      color: Colors.white,
                      size: 15,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'MagangKu',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                tooltip: 'Muat ulang',
              ),
              IconButton(
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout_rounded, color: Colors.white),
                tooltip: 'Keluar',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Halo, ${widget.user.name}!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Temukan peluang magang sesuai minat & jurusanmu',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.86),
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _HeaderStatBox(
                  label: 'Lowongan Aktif',
                  value: '$openCount',
                  icon: Icons.bolt_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HeaderStatBox(
                  label: 'Tersimpan',
                  value: '${_bookmarkedIds.length}',
                  icon: Icons.bookmark_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val.trim()),
            decoration: InputDecoration(
              hintText: 'Cari posisi, perusahaan, atau kota...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: _burgundyPrimary,
              ),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _borderSoft),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: _borderSoft),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: _burgundyPrimary,
                  width: 1.6,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ChoiceChip(
                  label: const Text('Tersimpan'),
                  selected: _onlyBookmarked,
                  selectedColor: _burgundyPrimary,
                  labelStyle: TextStyle(
                    color: _onlyBookmarked ? Colors.white : _purpleDeep,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: _borderSoft),
                  onSelected: (selected) {
                    setState(() => _onlyBookmarked = selected);
                  },
                ),
                const SizedBox(width: 8),
                ..._categories.map((cat) {
                  final isSelected =
                      !_onlyBookmarked && _selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: isSelected,
                      selectedColor: _purpleDeep,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : _purpleDeep,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: _borderSoft),
                      onSelected: (_) {
                        setState(() {
                          _onlyBookmarked = false;
                          _selectedCategory = cat;
                        });
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInternshipCard(InternshipModel item) {
    final isBookmarked = _bookmarkedIds.contains(item.id);
    final isOpen = item.status.toUpperCase() == 'OPEN';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderSoft),
        boxShadow: [
          BoxShadow(
            color: _purpleDeep.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openInternshipDetail(item),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6E8EE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.business_center_rounded,
                      color: _burgundyPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.position,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _purpleDeep,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.companyName,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: _burgundyPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _handleToggleBookmark(item),
                    icon: Icon(
                      isBookmarked
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: _burgundyPrimary,
                    ),
                    tooltip: isBookmarked ? 'Hapus bookmark' : 'Simpan lowongan',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: Color(0xFF6D5A64),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      item.location,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF6D5A64),
                      ),
                    ),
                  ),
                  if (item.deadline != null && item.deadline!.isNotEmpty)
                    Text(
                      'Tutup: ${item.deadline}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF8A4B08),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _InfoBadge(
                    label: isOpen ? 'OPEN' : 'CLOSED',
                    bgColor: isOpen
                        ? const Color(0xFFE7F6EC)
                        : const Color(0xFFFDE8EE),
                    textColor: isOpen
                        ? const Color(0xFF1B6E3A)
                        : _burgundyPrimary,
                  ),
                  if (item.category.isNotEmpty)
                    _InfoBadge(
                      label: item.category,
                      bgColor: const Color(0xFFF3E8F8),
                      textColor: _purpleDeep,
                    ),
                  _InfoBadge(
                    label: item.applyType.toUpperCase(),
                    bgColor: const Color(0xFFF9EBF0),
                    textColor: _burgundyDark,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredInternships;

    return Scaffold(
      backgroundColor: _softBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBurgundyHeader(),
            _buildSearchAndFilter(),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: _burgundyPrimary,
                      ),
                    )
                  : _errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: _burgundyDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: _burgundyPrimary,
                                  ),
                                  onPressed: _loadData,
                                  child: const Text('Coba Lagi'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          color: _burgundyPrimary,
                          onRefresh: _loadData,
                          child: items.isEmpty
                              ? ListView(
                                  padding: const EdgeInsets.all(32),
                                  children: const [
                                    SizedBox(height: 40),
                                    Icon(
                                      Icons.search_off_rounded,
                                      size: 48,
                                      color: _burgundyPrimary,
                                    ),
                                    SizedBox(height: 12),
                                    Text(
                                      'Belum ada lowongan yang cocok dengan filter.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Color(0xFF5A4A52),
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    6,
                                    16,
                                    24,
                                  ),
                                  itemCount: items.length,
                                  itemBuilder: (_, index) =>
                                      _buildInternshipCard(items[index]),
                                ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderStatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _HeaderStatBox({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _InfoBadge({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}