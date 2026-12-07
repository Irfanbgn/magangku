import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import '../../models/internship_model.dart';
import '../../service/internship_service.dart';

class InternshipFormScreen extends StatefulWidget {
  final InternshipService internshipService;
  final InternshipModel? initialInternship;

  const InternshipFormScreen({
    super.key,
    required this.internshipService,
    this.initialInternship,
  });

  @override
  State<InternshipFormScreen> createState() => _InternshipFormScreenState();
}

class _InternshipFormScreenState extends State<InternshipFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _positionController;
  late final TextEditingController _companyController;
  late final TextEditingController _locationController;
  late final TextEditingController _categoryController;
  late final TextEditingController _applyTargetController;
  late final TextEditingController _deadlineController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _requirementsController;

  late String _applyType;
  late String _status;

  bool _isSaving = false;
  String? _errorMessage;

  static const List<String> _applyTypes = ['url', 'email', 'whatsapp'];
  static const List<String> _statuses = ['open', 'closed'];

  bool get _isEditing => widget.initialInternship != null;

  @override
  void initState() {
    super.initState();
    final item = widget.initialInternship;

    _positionController = TextEditingController(text: item?.position ?? '');
    _companyController = TextEditingController(text: item?.companyName ?? '');
    _locationController = TextEditingController(text: item?.location ?? '');
    _categoryController = TextEditingController(text: item?.category ?? '');
    _applyTargetController =
        TextEditingController(text: item?.applyTarget ?? '');
    _deadlineController = TextEditingController(text: item?.deadline ?? '');
    _descriptionController =
        TextEditingController(text: item?.description ?? '');
    _requirementsController =
        TextEditingController(text: item?.requirements ?? '');

    final initialType = item?.applyType.toLowerCase() ?? 'url';
    _applyType = _applyTypes.contains(initialType) ? initialType : 'url';

    final initialStatus = item?.status.toLowerCase() ?? 'open';
    _status = _statuses.contains(initialStatus) ? initialStatus : 'open';
  }

  @override
  void dispose() {
    _positionController.dispose();
    _companyController.dispose();
    _locationController.dispose();
    _categoryController.dispose();
    _applyTargetController.dispose();
    _deadlineController.dispose();
    _descriptionController.dispose();
    _requirementsController.dispose();
    super.dispose();
  }

  String _formatApiError(ApiException e) {
    if (e.errors != null && e.errors!.isNotEmpty) {
      final messages = <String>[];
      for (final value in e.errors!.values) {
        if (value is List && value.isNotEmpty) {
          messages.add(value.first.toString());
        }
      }
      if (messages.isNotEmpty) return messages.join('\n');
    }
    return e.message;
  }

  String _targetHint() {
    switch (_applyType) {
      case 'email':
        return 'Contoh: hr@perusahaan.com';
      case 'whatsapp':
        return 'Contoh: 081234567890 atau 6281234567890';
      default:
        return 'Contoh: https://forms.gle/... atau https://career.com';
    }
  }

  Future<void> _handleSubmit() async {
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final deadlineText = _deadlineController.text.trim();
    final internshipData = InternshipModel(
      id: widget.initialInternship?.id ?? 0,
      position: _positionController.text.trim(),
      companyName: _companyController.text.trim(),
      location: _locationController.text.trim(),
      category: _categoryController.text.trim(),
      applyType: _applyType,
      applyTarget: _applyTargetController.text.trim(),
      deadline: deadlineText.isEmpty ? null : deadlineText,
      status: _status,
      description: _descriptionController.text.trim(),
      requirements: _requirementsController.text.trim(),
    );

    try {
      if (_isEditing) {
        await widget.internshipService.updateInternship(
          widget.initialInternship!.id,
          internshipData,
        );
      } else {
        await widget.internshipService.createInternship(internshipData);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = _formatApiError(e));
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Gagal menyimpan data lowongan.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Lowongan' : 'Tambah Lowongan'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _positionController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Posisi Magang',
                    hintText: 'Contoh: Flutter Developer Intern',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Posisi wajib diisi' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _companyController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nama Perusahaan',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Nama perusahaan wajib diisi'
                      : null,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _locationController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Lokasi',
                          hintText: 'Medan / Remote',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Lokasi wajib diisi'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _categoryController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Kategori',
                          hintText: 'IT & Software',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Kategori wajib diisi'
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _applyType,
                        decoration: const InputDecoration(
                          labelText: 'Tipe Apply',
                          border: OutlineInputBorder(),
                        ),
                        items: _applyTypes
                            .map(
                              (t) => DropdownMenuItem(
                                value: t,
                                child: Text(t.toUpperCase()),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _applyType = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _status,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          border: OutlineInputBorder(),
                        ),
                        items: _statuses
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(s.toUpperCase()),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _status = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _applyTargetController,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Target Apply',
                    hintText: _targetHint(),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Target apply wajib diisi'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _deadlineController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Deadline (Opsional)',
                    hintText: 'Contoh: 2026-12-20',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Pekerjaan',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Deskripsi wajib diisi'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _requirementsController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Kualifikasi / Persyaratan',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Persyaratan wajib diisi'
                      : null,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _isSaving ? null : _handleSubmit,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            _isEditing
                                ? 'Simpan Perubahan'
                                : 'Publikasikan Lowongan',
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}