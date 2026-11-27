import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/utils/date_format.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/detail_row.dart';
import 'package:provider/provider.dart';

/// Detail satu pengalaman. Tombol hapus muncul setelah login, dan halaman
/// ditutup dengan hasil true kalau entrinya berhasil dihapus.
class ExperienceDetailScreen extends StatelessWidget {
  const ExperienceDetailScreen({required this.experience, super.key});

  final Experience experience;

  Future<void> _delete(BuildContext context) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final api = context.read<ApiClient>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus pengalaman'),
        content: Text('Yakin ingin menghapus "${experience.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final deleted = await callWithAuth<bool>(context, (token) async {
      await api.deleteExperience(experience.id!, token: token);
      return true;
    });
    if (deleted != true) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Pengalaman dihapus.')));
    navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final canDelete =
        context.watch<AuthState>().isLoggedIn && experience.id != null;
    final startedAt = experience.startedAt;
    final endedAt = experience.endedAt;

    return Scaffold(
      appBar: AppBar(
        title: Text(experience.title),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        actions: [
          if (canDelete)
            IconButton(
              tooltip: 'Hapus pengalaman',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (experience.hasThumbnail) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        experience.thumbnail!,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox(
                              height: 120,
                              child: Center(
                                child: Text('Gambar gagal dimuat.'),
                              ),
                            ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(experience.title, style: textTheme.headlineSmall),
                  const SizedBox(height: 12),
                  Text(experience.description),
                  const SizedBox(height: 16),
                  DetailRow('Kategori', experience.categoryLabel),
                  DetailRow('Status', experience.statusLabel),
                  if (startedAt != null)
                    DetailRow('Mulai', formatDate(startedAt.toLocal())),
                  if (endedAt != null)
                    DetailRow('Selesai', formatDate(endedAt.toLocal())),
                  DetailRow('Bintang', '${experience.starCount}'),
                  if (experience.starredByNames.isNotEmpty)
                    DetailRow('Disukai', experience.starredByNames),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
