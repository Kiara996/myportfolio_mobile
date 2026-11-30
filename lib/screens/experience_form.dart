import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/screens/experience_list_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/utils/date_format.dart';
import 'package:myportofolio_mobile/utils/form_validators.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Form tambah pengalaman. Isinya dikirim ke API dengan token login, jadi
/// hanya superuser yang berhasil menyimpan. Tanggal mulai diisi server.
class ExperienceFormPage extends StatefulWidget {
  const ExperienceFormPage({super.key});

  @override
  State<ExperienceFormPage> createState() => _ExperienceFormPageState();
}

class _ExperienceFormPageState extends State<ExperienceFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _thumbnailController = TextEditingController();
  final _endController = TextEditingController();

  String _category = 'full-time';
  DateTime? _endedAt;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _thumbnailController.dispose();
    _endController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label, {String? hint, Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      hintText: hint ?? label,
      suffixIcon: suffix,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(5.0)),
    );
  }

  String? _validateTitle(String? value) =>
      requiredText(value, 'Nama pengalaman tidak boleh kosong!') ??
      maxLength(value, 255, 'Nama pengalaman maksimal 255 karakter!') ??
      notOnlyHtml(value, 'Nama pengalaman tidak boleh hanya berisi tag HTML!');

  String? _validateDescription(String? value) =>
      requiredText(value, 'Deskripsi pengalaman tidak boleh kosong!') ??
      notOnlyHtml(value, 'Deskripsi tidak boleh hanya berisi tag HTML!');

  Future<void> _pickEnd() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _endedAt ?? now,
      firstDate: DateTime(1990),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null) return;
    setState(() {
      _endedAt = picked;
      _endController.text = formatDate(picked);
    });
  }

  void _clearEnd() {
    setState(() {
      _endedAt = null;
      _endController.clear();
    });
  }

  void _resetForm() {
    _formKey.currentState!.reset();
    setState(() {
      _category = 'full-time';
      _endedAt = null;
      _endController.clear();
    });
  }

  Experience _buildExperience() {
    final thumbnail = _thumbnailController.text.trim();

    return Experience(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _category,
      thumbnail: thumbnail.isEmpty ? null : thumbnail,
      endedAt: _endedAt?.toUtc(),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final api = context.read<ApiClient>();

    setState(() => _isSubmitting = true);
    final created = await callWithAuth(
      context,
      (token) => api.createExperience(_buildExperience(), token: token),
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (created != null) _showCreated(created);
  }

  void _showCreated(Experience experience) {
    final navigator = Navigator.of(context);
    final endedAt = experience.endedAt;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Pengalaman berhasil ditambahkan!'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nama: ${experience.title}'),
                Text('Deskripsi: ${experience.description}'),
                Text('Kategori: ${experience.categoryLabel}'),
                Text('Thumbnail: ${experience.thumbnail ?? '-'}'),
                Text(
                  'Selesai: ${endedAt == null ? experience.statusLabel : formatDate(endedAt.toLocal())}',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Tambah Lagi'),
              onPressed: () {
                Navigator.pop(dialogContext);
                _resetForm();
              },
            ),
            FilledButton(
              child: const Text('Lihat Daftar'),
              onPressed: () {
                Navigator.pop(dialogContext);
                navigator.pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => const ExperienceListScreen(),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Experience Form'),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
      ),
      drawer: const LeftDrawer(),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        // SingleChildScrollView menjaga semua field tetap terjangkau saat keyboard muncul.
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _gap(
                      TextFormField(
                        controller: _titleController,
                        decoration: _decoration(
                          'Nama Pengalaman',
                          hint: 'Contoh: Freelance Photographer di Bali',
                        ),
                        validator: _validateTitle,
                      ),
                    ),
                    _gap(
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 4,
                        decoration: _decoration(
                          'Deskripsi Pengalaman',
                          hint: 'Ceritakan pengalamanmu...',
                        ),
                        validator: _validateDescription,
                      ),
                    ),
                    _gap(
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        isExpanded: true,
                        decoration: _decoration('Kategori Pengalaman'),
                        items: [
                          for (final entry in experienceCategories.entries)
                            DropdownMenuItem(
                              value: entry.key,
                              child: Text(entry.value),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _category = value!),
                      ),
                    ),
                    _gap(
                      TextFormField(
                        controller: _thumbnailController,
                        keyboardType: TextInputType.url,
                        decoration: _decoration(
                          'URL Thumbnail',
                          hint: 'URL gambar (opsional)',
                        ),
                        validator: optionalImageUrl,
                      ),
                    ),
                    _gap(
                      TextFormField(
                        controller: _endController,
                        readOnly: true,
                        onTap: _pickEnd,
                        decoration: _decoration(
                          'Tanggal Selesai',
                          hint: 'Kosongkan jika masih berlangsung',
                          suffix: _endedAt == null
                              ? const Icon(Icons.calendar_today)
                              : IconButton(
                                  tooltip: 'Hapus tanggal selesai',
                                  icon: const Icon(Icons.clear),
                                  onPressed: _clearEnd,
                                ),
                        ),
                      ),
                    ),
                    _gap(
                      FilledButton(
                        onPressed: _isSubmitting ? null : _submit,
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Simpan'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _gap(Widget child) =>
      Padding(padding: const EdgeInsets.all(8), child: child);
}
