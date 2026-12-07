import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../models/internship_model.dart';
import '../../models/user_model.dart';
import '../../service/internship_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  final InternshipService? internshipService;
  final ApiClient apiClient;
  final UserModel? currentUser;
  final VoidCallback? onLogout;

  const AdminDashboardScreen({
    super.key,
    this.internshipService,
    required this.apiClient,
    this.currentUser,
    this.onLogout,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const Color _burgundy = Color(0xFF5A1836);
  static const Color _purple = Color(0xFF3B1D5E);
  static const Color _surfaceBg = Color(0xFFF8F4F7);

  late final InternshipService _service;
  final TextEditingController _searchController = TextEditingController();

  List<InternshipModel> _items = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _statusFilter = 'all'; // all | open | closed

  @override
  void initState() {
    super.initState();
    _service = InternshipService(widget.apiClient);
    _loadInternships();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInternships() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _service.fetchInternships(
        search: _searchController.text,
      );
      if (!mounted) return;
      setState(() {
        _items = result;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat data lowongan.';
        _isLoading = false;
      });
    }
  }

  List<InternshipModel> get _filteredItems {
    if (_statusFilter == 'all') return _items;
    return _items
        .where((item) => item.status.toLowerCase() == _statusFilter)
        .toList();
  }

  int get _openCount => _items.where((e) => e.isOpen).length;
  int get _closedCount => _items.length - _openCount;

  Future<void> _toggleStatus(InternshipModel item) async {
    final nextStatus = item.isOpen ? 'closed' : 'open';
    final updatedPayload = InternshipModel(
      id: item.id,
      companyName: item.companyName,
      position: item.position,
      category: item.category,
      location: item.location,
      description: item.description,
      requirements: item.requirements,
      deadline: item.deadline,
      applyType: item.applyType,
      applyTarget: item.applyTarget,
      status: nextStatus,
    );

    try {
      final saved = await _service.updateInternship(item.id, updatedPayload);
      if (!mounted) return;
      setState(() {
        final idx = _items.indexWhere((e) => e.id == item.id);
        if (idx != -1) _items[idx] = saved;
      });
      _showSnack('Status lowongan diubah menjadi ${saved.status.toUpperCase()}');
    } on ApiException catch (e) {
      if (!mounted) return;
      _showSnack(e.message, isError: true);
    }
  }

  Future<void> _confirmDelete(InternshipModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Lowongan'),
        content: Text('Yakin ingin menghapus "${item.position}" di ${item.companyName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _burgundy),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _service.deleteInternship(item.id);
      if (!mounted) return;
      setState(() {
        _items.removeWhere((e) => e.id == item.id);
      });
      _showSnack('Lowongan berhasil dihapus');
    } on ApiException catch (e) {
      if (!mounted) return;
      _showSnack(e.message, isError: true);
    }
  }

  Future<void> _openFormSheet({InternshipModel? existing}) async {
    final result = await showModalBottomSheet<InternshipModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _InternshipFormSheet(
        service: _service,
        existing: existing,
        accentColor: _burgundy,
      ),
    );

    if (result == null || !mounted) return;

    setState(() {
      if (existing == null) {
        _items.insert(0, result);
      } else {
        final idx = _items.indexWhere((e) => e.id == existing.id);
        if (idx != -1) {
          _items[idx] = result;
        } else {
          _loadInternships();
        }
      }
    });

    _showSnack(
      existing == null
          ? 'Lowongan baru berhasil ditambahkan'
          : 'Lowongan berhasil diperbarui',
    );
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : _burgundy,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleItems = _filteredItems;
    final adminName = widget.currentUser?.name.isNotEmpty == true
        ? widget.currentUser!.name
        : 'Admin MagangKu';

    return Scaffold(
      backgroundColor: _surfaceBg,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openFormSheet(),
        backgroundColor: _burgundy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Lowongan'),
      ),
      body: RefreshIndicator(
        color: _burgundy,
        onRefresh: _loadInternships,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  20,
                  MediaQuery.of(context).padding.top + 16,
                  20,
                  22,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_burgundy, _purple],
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(28),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dashboard Admin',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                adminName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: _loadInternships,
                          tooltip: 'Refresh',
                          icon: const Icon(Icons.refresh, color: Colors.white),
                        ),
                        if (widget.onLogout != null)
                          IconButton(
                            onPressed: widget.onLogout,
                            tooltip: 'Keluar',
                            icon: const Icon(Icons.logout, color: Colors.white),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _AdminStatCard(
                            label: 'Total',
                            value: '${_items.length}',
                            icon: Icons.work_outline,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _AdminStatCard(
                            label: 'Open',
                            value: '$_openCount',
                            icon: Icons.check_circle_outline,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _AdminStatCard(
                            label: 'Closed',
                            value: '$_closedCount',
                            icon: Icons.lock_outline,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onSubmitted: (_) => _loadInternships(),
                      decoration: InputDecoration(
                        hintText: 'Cari posisi, perusahaan, atau lokasi...',
                        filled: true,
                        fillColor: Colors.white,
                        prefixIcon: const Icon(Icons.search, color: _burgundy),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.arrow_forward),
                          onPressed: _loadInternships,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _FilterChipItem(
                          label: 'Semua',
                          selected: _statusFilter == 'all',
                          activeColor: _burgundy,
                          onTap: () => setState(() => _statusFilter = 'all'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipItem(
                          label: 'Open',
                          selected: _statusFilter == 'open',
                          activeColor: _burgundy,
                          onTap: () => setState(() => _statusFilter = 'open'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipItem(
                          label: 'Closed',
                          selected: _statusFilter == 'closed',
                          activeColor: _burgundy,
                          onTap: () => setState(() => _statusFilter = 'closed'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: _burgundy),
                ),
              )
            else if (_errorMessage != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: _burgundy),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: _burgundy),
                          onPressed: _loadInternships,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (visibleItems.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    'Belum ada data lowongan untuk filter ini.',
                    style: TextStyle(color: Color(0xFF6D5A64)),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 92),
                sliver: SliverList.separated(
                  itemCount: visibleItems.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, index) {
                    final item = visibleItems[index];
                    return _AdminInternshipCard(
                      item: item,
                      accentColor: _burgundy,
                      onEdit: () => _openFormSheet(existing: item),
                      onToggleStatus: () => _toggleStatus(item),
                      onDelete: () => _confirmDelete(item),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AdminStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _AdminStatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: activeColor,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : const Color(0xFF3A2430),
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _AdminInternshipCard extends StatelessWidget {
  final InternshipModel item;
  final Color accentColor;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;
  final VoidCallback onDelete;

  const _AdminInternshipCard({
    required this.item,
    required this.accentColor,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isOpen = item.isOpen;

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFEDE3EA)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.position,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF25131D),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.companyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isOpen
                        ? const Color(0xFFE6F4EA)
                        : const Color(0xFFFCE8E6),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isOpen
                          ? const Color(0xFF137333)
                          : const Color(0xFFC5221F),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.place_outlined, size: 15, color: Color(0xFF6D5A64)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${item.location} • ${item.category}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF6D5A64)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Apply via ${item.applyType.toUpperCase()}: ${item.applyTarget}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Color(0xFF6D5A64)),
            ),
            const Divider(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: onToggleStatus,
                  icon: Icon(
                    isOpen ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    size: 17,
                  ),
                  label: Text(isOpen ? 'Tutup' : 'Buka'),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Hapus',
                  icon: Icon(Icons.delete_outline, color: Colors.red.shade700, size: 20),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InternshipFormSheet extends StatefulWidget {
  final InternshipService service;
  final InternshipModel? existing;
  final Color accentColor;

  const _InternshipFormSheet({
    required this.service,
    required this.existing,
    required this.accentColor,
  });

  @override
  State<_InternshipFormSheet> createState() => _InternshipFormSheetState();
}

class _InternshipFormSheetState extends State<_InternshipFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _companyCtrl;
  late final TextEditingController _positionCtrl;
  late final TextEditingController _categoryCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _deadlineCtrl;
  late final TextEditingController _applyTargetCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _reqCtrl;

  late String _applyType;
  late String _status;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _companyCtrl = TextEditingController(text: e?.companyName ?? '');
    _positionCtrl = TextEditingController(text: e?.position ?? '');
    _categoryCtrl = TextEditingController(text: e?.category ?? '');
    _locationCtrl = TextEditingController(text: e?.location ?? '');
    _deadlineCtrl = TextEditingController(text: e?.deadline ?? '');
    _applyTargetCtrl = TextEditingController(text: e?.applyTarget ?? '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _reqCtrl = TextEditingController(text: e?.requirements ?? '');
    _applyType = (e?.applyType ?? 'url').toLowerCase();
    if (!['url', 'whatsapp', 'email'].contains(_applyType)) {
      _applyType = 'url';
    }
    _status = (e?.status ?? 'open').toLowerCase() == 'closed' ? 'closed' : 'open';
  }

  @override
  void dispose() {
    _companyCtrl.dispose();
    _positionCtrl.dispose();
    _categoryCtrl.dispose();
    _locationCtrl.dispose();
    _deadlineCtrl.dispose();
    _applyTargetCtrl.dispose();
    _descCtrl.dispose();
    _reqCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);

    final payload = InternshipModel(
      id: widget.existing?.id ?? 0,
      companyName: _companyCtrl.text.trim(),
      position: _positionCtrl.text.trim(),
      category: _categoryCtrl.text.trim(),
      location: _locationCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      requirements: _reqCtrl.text.trim(),
      deadline: _deadlineCtrl.text.trim().isEmpty ? null : _deadlineCtrl.text.trim(),
      applyType: _applyType,
      applyTarget: _applyTargetCtrl.text.trim(),
      status: _status,
    );

    try {
      final saved = widget.existing == null
          ? await widget.service.createInternship(payload)
          : await widget.service.updateInternship(widget.existing!.id, payload);
      if (!mounted) return;
      Navigator.pop(context, saved);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red.shade700),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan data lowongan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 20, bottomInset + 20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.existing == null ? 'Tambah Lowongan' : 'Edit Lowongan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: widget.accentColor,
                ),
              ),
              const SizedBox(height: 14),
              _field(_positionCtrl, 'Posisi Magang *'),
              const SizedBox(height: 10),
              _field(_companyCtrl, 'Nama Perusahaan *'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _field(_categoryCtrl, 'Kategori *')),
                  const SizedBox(width: 10),
                  Expanded(child: _field(_locationCtrl, 'Lokasi *')),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _applyType,
                      decoration: const InputDecoration(labelText: 'Tipe Apply'),
                      items: const [
                        DropdownMenuItem(value: 'url', child: Text('URL')),
                        DropdownMenuItem(value: 'whatsapp', child: Text('WhatsApp')),
                        DropdownMenuItem(value: 'email', child: Text('Email')),
                      ],
                      onChanged: (v) => setState(() => _applyType = v ?? 'url'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _status,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(value: 'open', child: Text('OPEN')),
                        DropdownMenuItem(value: 'closed', child: Text('CLOSED')),
                      ],
                      onChanged: (v) => setState(() => _status = v ?? 'open'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _field(_applyTargetCtrl, 'Target Apply (Link / No. WA / Email) *'),
              const SizedBox(height: 10),
              _field(_deadlineCtrl, 'Deadline (opsional, mis. 2026-12-31)', required: false),
              const SizedBox(height: 10),
              _field(_descCtrl, 'Deskripsi *', maxLines: 3),
              const SizedBox(height: 10),
              _field(_reqCtrl, 'Kualifikasi *', maxLines: 3),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.accentColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _submitting ? null : _submit,
                  child: Text(
                    _submitting
                        ? 'Menyimpan...'
                        : (widget.existing == null ? 'Simpan Lowongan' : 'Perbarui Lowongan'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = true,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: required
          ? (val) => (val == null || val.trim().isEmpty) ? 'Wajib diisi' : null
          : null,
    );
  }
}