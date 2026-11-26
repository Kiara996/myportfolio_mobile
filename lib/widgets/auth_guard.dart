import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:provider/provider.dart';

/// Memastikan pengguna sudah login. Kalau belum, membuka [LoginScreen] dan
/// mengembalikan true hanya jika loginnya berhasil.
Future<bool> ensureLoggedIn(BuildContext context) async {
  if (context.read<AuthState>().isLoggedIn) return true;

  final loggedIn = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (_) => const LoginScreen()),
  );
  return loggedIn ?? false;
}

/// Menjalankan [request] dengan token sesi. Hasilnya null kalau batal login
/// atau gagal, dan alasannya sudah tampil lewat SnackBar.
Future<T?> callWithAuth<T>(
  BuildContext context,
  Future<T> Function(String token) request,
) async {
  // Diambil sebelum await agar context tidak dipakai setelah jeda async.
  final auth = context.read<AuthState>();
  final messenger = ScaffoldMessenger.of(context);

  if (!await ensureLoggedIn(context)) return null;

  try {
    return await request(auth.token!);
  } on ApiException catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(e.userMessage)));
    if (e.statusCode == 401) {
      // Token sudah tidak berlaku, jadi sesi diakhiri dan login diminta lagi.
      await auth.logout();
      if (context.mounted) await ensureLoggedIn(context);
    }
  } on Exception catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(describeError(e))));
  }
  return null;
}
