import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

/// Daftar dari API dengan kondisi loading, error, kosong, dan refresh.
class ApiListView<T> extends StatefulWidget {
  const ApiListView({
    required this.loader,
    required this.itemBuilder,
    required this.errorText,
    required this.emptyText,
    super.key,
  });

  final Future<List<T>> Function() loader;

  final Widget Function(
    BuildContext context,
    T item,
    Future<void> Function() reload,
  )
  itemBuilder;
  final String errorText;
  final String emptyText;

  @override
  State<ApiListView<T>> createState() => _ApiListViewState<T>();
}

class _ApiListViewState<T> extends State<ApiListView<T>> {
  late Future<List<T>> _future;

  @override
  void initState() {
    super.initState();
    // Dibuat di initState, bukan build, agar tidak request ulang tiap rebuild.
    _future = widget.loader();
  }

  Future<void> _reload() async {
    final future = widget.loader();
    setState(() {
      _future = future;
    });
    try {
      await future;
    } on Object {
      // Errornya sudah ditampilkan oleh FutureBuilder.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<T>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${widget.errorText} ${describeError(snapshot.error!)}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        final items = snapshot.data ?? <T>[];
        if (items.isEmpty) {
          // Dibungkus agar tarik-untuk-refresh tetap jalan di daftar kosong.
          return RefreshIndicator(
            onRefresh: _reload,
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Center(child: Text(widget.emptyText)),
                ),
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(8),
            itemCount: items.length,
            itemBuilder: (context, index) =>
                widget.itemBuilder(context, items[index], _reload),
          ),
        );
      },
    );
  }
}
