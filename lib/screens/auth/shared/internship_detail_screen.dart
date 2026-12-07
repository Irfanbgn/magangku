import 'package:flutter/material.dart';
import '../../../core/api_client.dart';
import '../../../core/apply_launcher.dart';
import '../../../models/internship_model.dart';
import '../../../service/bookmark_service.dart';

class InternshipDetailScreen extends StatefulWidget {
  final InternshipModel internship;
  final BookmarkService? bookmarkService;
  final bool initialBookmarked;
  final ValueChanged<bool>? onBookmarkChanged;

  const InternshipDetailScreen({
    super.key,
    required this.internship,
    this.bookmarkService,
    this.initialBookmarked = false,
    this.onBookmarkChanged,
  });

  @override
  State<InternshipDetailScreen> createState() => _InternshipDetailScreenState();
}

class _InternshipDetailScreenState extends State<InternshipDetailScreen> {
  late bool _isBookmarked;
  bool _isTogglingBookmark = false;
  bool _isApplying = false;

  @override
  void initState() {
    super.initState();
    _isBookmarked = widget.initialBookmarked;
  }

  Future<void> _handleToggleBookmark() async {
    if (widget.bookmarkService == null || _isTogglingBookmark) return;

    setState(() => _isTogglingBookmark = true);
    try {
      final result =
          await widget.bookmarkService!.toggleBookmark(widget.internship.id);
      if (!mounted) return;
      setState(() => _isBookmarked = result);
      widget.onBookmarkChanged?.call(result);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result
                ? 'Lowongan disimpan ke Bookmark.'
                : 'Lowongan dihapus dari Bookmark.',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) setState(() => _isTogglingBookmark = false);
    }
  }

  Future<void> _handleApply() async {
    if (_isApplying) return;
    setState(() => _isApplying = true);

    try {
      await ApplyLauncher.launchApply(widget.internship);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isApplying = false);
    }
  }

  String _applyButtonText() {
    switch (widget.internship.applyType.toLowerCase()) {
      case 'whatsapp':
        return 'Lamar via WhatsApp';
      case 'email':
        return 'Lamar via Email';
      default:
        return 'Lamar via Website';
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.internship;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Lowongan'),
        actions: [
          if (widget.bookmarkService != null)
            IconButton(
              onPressed: _isTogglingBookmark ? null : _handleToggleBookmark,
              icon: Icon(
                _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                color: _isBookmarked ? colorScheme.primary : null,
              ),
              tooltip: _isBookmarked ? 'Hapus Bookmark' : 'Simpan Bookmark',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: item.isOpen
                        ? Colors.green.withValues(alpha: 0.15)
                        : Colors.red.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.isOpen ? 'OPEN' : 'CLOSED',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: item.isOpen ? Colors.green[800] : Colors.red[800],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  item.category,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colorScheme.primary,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              item.position,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              item.companyName,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 16),
            _DetailMetaRow(
              icon: Icons.location_on_outlined,
              label: 'Lokasi',
              value: item.location,
            ),
            if (item.deadline != null && item.deadline!.isNotEmpty)
              _DetailMetaRow(
                icon: Icons.event_outlined,
                label: 'Batas Lamaran',
                value: item.deadline!,
              ),
            _DetailMetaRow(
              icon: Icons.send_outlined,
              label: 'Jalur Pendaftaran',
              value: '${item.applyType.toUpperCase()} (${item.applyTarget})',
            ),
            const Divider(height: 32),
            Text(
              'Deskripsi Pekerjaan',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              item.description,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                  ),
            ),
            const SizedBox(height: 24),
            Text(
              'Kualifikasi / Persyaratan',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              item.requirements,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                  ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: (!item.isOpen || _isApplying) ? null : _handleApply,
            icon: const Icon(Icons.open_in_new),
            label: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                item.isOpen ? _applyButtonText() : 'Lowongan Ditutup',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailMetaRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailMetaRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}