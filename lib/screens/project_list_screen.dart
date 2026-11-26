import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/project.dart';
import 'package:myportofolio_mobile/screens/project_detail_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/api_list_view.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

/// Daftar proyek dari API. Bisa dibuka tanpa login.
class ProjectListScreen extends StatelessWidget {
  const ProjectListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final api = context.read<ApiClient>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Projects'),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
      ),
      drawer: const LeftDrawer(),
      body: ApiListView<Project>(
        loader: api.getProjects,
        errorText: 'Gagal memuat proyek.',
        emptyText: 'Belum ada proyek.',
        itemBuilder: (context, project, reload) => Card(
          child: ListTile(
            title: Text(project.title),
            subtitle: Text(
              '${project.cameraGear}\n${project.story}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            isThreeLine: true,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_border, size: 18),
                const SizedBox(width: 4),
                Text('${project.starCount}'),
              ],
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProjectDetailScreen(project: project),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
