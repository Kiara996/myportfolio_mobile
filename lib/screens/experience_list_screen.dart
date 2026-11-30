import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/screens/experience_detail_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/api_list_view.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Daftar pengalaman dari API. Bisa dibuka tanpa login.
class ExperienceListScreen extends StatelessWidget {
  const ExperienceListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final api = context.read<ApiClient>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Experiences'),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
      ),
      drawer: const LeftDrawer(),
      body: ApiListView<Experience>(
        loader: api.getExperiences,
        errorText: 'Gagal memuat pengalaman.',
        emptyText: 'Belum ada pengalaman.',
        itemBuilder: (context, experience, reload) => Card(
          child: ListTile(
            title: Text(experience.title),
            subtitle: Text(
              '${experience.categoryLabel} | ${experience.statusLabel}\n'
              '${experience.description}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_border, size: 18),
                const SizedBox(width: 4),
                Text('${experience.starCount}'),
              ],
            ),
            onTap: () async {
              final deleted = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ExperienceDetailScreen(experience: experience),
                ),
              );
              // Entri yang baru dihapus harus langsung hilang dari daftar.
              if (deleted == true) await reload();
            },
          ),
        ),
      ),
    );
  }
}
