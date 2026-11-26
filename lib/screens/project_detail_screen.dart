import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/project.dart';
import 'package:myportofolio_mobile/widgets/detail_row.dart';

/// Detail satu proyek. Gambar hanya ditampilkan kalau URL-nya terisi.
class ProjectDetailScreen extends StatelessWidget {
  const ProjectDetailScreen({required this.project, super.key});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(project.title),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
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
                  if (project.hasImage) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        project.imageUrl!,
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
                  Text(project.title, style: textTheme.headlineSmall),
                  const SizedBox(height: 12),
                  Text(project.story),
                  const SizedBox(height: 16),
                  DetailRow('Kamera', project.cameraGear),
                  DetailRow('Pengaturan', project.captureSettings),
                  DetailRow('Editing', project.editingLabel),
                  if ((project.locationTaken ?? '').isNotEmpty)
                    DetailRow('Lokasi', project.locationTaken!),
                  if ((project.takenAt ?? '').isNotEmpty)
                    DetailRow('Tanggal', project.takenAt!),
                  DetailRow('Bintang', '${project.starCount}'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
