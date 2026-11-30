import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:myportofolio_mobile/screens/menu.dart';
import 'package:myportofolio_mobile/screens/experience_form.dart';
import 'package:myportofolio_mobile/screens/experience_list_screen.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/screens/project_form.dart';
import 'package:myportofolio_mobile/utils/date_format.dart';

import 'support/fake_backend.dart';

const _path = '/api/v1/experiences/';

Future<void> openDrawer(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Open navigation menu'));
  await tester.pumpAndSettle();
}

Future<void> openFormFromCard(
  WidgetTester tester,
  FakeBackend backend, {
  Size size = const Size(400, 900),
}) async {
  await pumpApp(tester, backend, size: size);
  await signIn(tester);
  // Di layar pendek kartunya ada di bawah lipatan, jadi scroll dulu.
  await tester.ensureVisible(find.text('Tambah Pengalaman'));
  await tester.tap(find.text('Tambah Pengalaman'));
  await tester.pumpAndSettle();
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

Future<void> save(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Simpan'));
  await tester.tap(find.text('Simpan'));
  await tester.pumpAndSettle();
}

/// Buka date picker lewat field lalu konfirmasi tanggal default (hari ini).
Future<void> pickToday(WidgetTester tester, String label) async {
  await tester.ensureVisible(field(label));
  await tester.tap(field(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> fillRequired(WidgetTester tester) async {
  await tester.enterText(field('Nama Pengalaman'), 'Fotografer Lepas');
  await tester.enterText(field('Deskripsi Pengalaman'), 'Liputan acara kampus');
}

Map<String, dynamic> postedBody(FakeBackend backend) =>
    jsonDecode(backend.lastRequestTo(_path)!.body) as Map<String, dynamic>;

void main() {
  group('navigasi dan guard', () {
    testWidgets('kartu Tambah Pengalaman membuka form dan bisa kembali', (
      tester,
    ) async {
      await openFormFromCard(tester, FakeBackend());
      expect(find.byType(ExperienceFormPage), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(MyHomePage), findsOneWidget);
    });

    testWidgets('drawer membuka form Pengalaman dan Home membawa kembali', (
      tester,
    ) async {
      await pumpApp(tester, FakeBackend());
      await signIn(tester);

      await openDrawer(tester);
      await tester.tap(find.text('Add Experience'));
      await tester.pumpAndSettle();
      expect(find.byType(ExperienceFormPage), findsOneWidget);

      await openDrawer(tester);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.byType(MyHomePage), findsOneWidget);
      expect(find.byType(ExperienceFormPage), findsNothing);
    });

    testWidgets('drawer di form Pengalaman bisa pindah ke Add Project', (
      tester,
    ) async {
      await openFormFromCard(tester, FakeBackend());

      await openDrawer(tester);
      await tester.tap(find.text('Add Project'));
      await tester.pumpAndSettle();
      expect(find.byType(ProjectFormPage), findsOneWidget);
    });

    testWidgets('belum login diarahkan ke layar login lebih dulu', (
      tester,
    ) async {
      await pumpApp(tester, FakeBackend());
      await tester.ensureVisible(find.text('Tambah Pengalaman'));
      await tester.tap(find.text('Tambah Pengalaman'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(ExperienceFormPage), findsNothing);

      await tester.enterText(field('Username'), 'owner');
      await tester.enterText(field('Password'), validPassword);
      await tester.tap(find.widgetWithText(FilledButton, 'Login'));
      await tester.pumpAndSettle();

      expect(find.byType(ExperienceFormPage), findsOneWidget);
    });
  });

  group('validasi', () {
    testWidgets('field wajib kosong menampilkan pesan error tanpa request', (
      tester,
    ) async {
      final backend = FakeBackend();
      await openFormFromCard(tester, backend);
      await save(tester);

      expect(find.text('Nama pengalaman tidak boleh kosong!'), findsOneWidget);
      expect(
        find.text('Deskripsi pengalaman tidak boleh kosong!'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(backend.lastRequestTo(_path), isNull);
    });

    testWidgets('input hanya spasi dianggap kosong', (tester) async {
      await openFormFromCard(tester, FakeBackend());
      await tester.enterText(field('Nama Pengalaman'), '    ');
      await save(tester);

      expect(find.text('Nama pengalaman tidak boleh kosong!'), findsOneWidget);
    });

    testWidgets('nama yang cuma tag HTML ditolak', (tester) async {
      final backend = FakeBackend();
      await openFormFromCard(tester, backend);
      await fillRequired(tester);
      await tester.enterText(field('Nama Pengalaman'), '<b></b>');
      await save(tester);

      expect(
        find.text('Nama pengalaman tidak boleh hanya berisi tag HTML!'),
        findsOneWidget,
      );
      expect(backend.lastRequestTo(_path), isNull);
    });

    testWidgets('nama lebih dari 255 karakter ditolak', (tester) async {
      await openFormFromCard(tester, FakeBackend());
      await fillRequired(tester);
      await tester.enterText(field('Nama Pengalaman'), 'a' * 256);
      await save(tester);

      expect(
        find.text('Nama pengalaman maksimal 255 karakter!'),
        findsOneWidget,
      );
    });

    testWidgets('thumbnail bukan URL ditolak, kosong diterima', (tester) async {
      final backend = FakeBackend();
      await openFormFromCard(tester, backend);
      await fillRequired(tester);

      await tester.enterText(field('URL Thumbnail'), 'bukan-url');
      await save(tester);
      expect(find.textContaining('http://'), findsOneWidget);
      expect(backend.lastRequestTo(_path), isNull);

      await tester.enterText(field('URL Thumbnail'), '');
      await save(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
    });
  });

  group('kirim ke API', () {
    testWidgets('input minimal dikirim dengan token tanpa field read-only', (
      tester,
    ) async {
      final backend = FakeBackend();
      await openFormFromCard(tester, backend);
      await fillRequired(tester);
      await save(tester);

      final request = backend.lastRequestTo(_path)!;
      expect(request.headers['Authorization'], 'Token $validToken');
      expect(request.headers['Content-Type'], contains('application/json'));
      expect(postedBody(backend), {
        'title': 'Fotografer Lepas',
        'description': 'Liputan acara kampus',
        'category': 'full-time',
      });

      expect(find.text('Pengalaman berhasil ditambahkan!'), findsOneWidget);
      expect(find.text('Nama: Fotografer Lepas'), findsOneWidget);
      expect(find.text('Kategori: Full-Time'), findsOneWidget);
      expect(find.text('Selesai: Sedang berlangsung'), findsOneWidget);
    });

    testWidgets('kategori, thumbnail, dan tanggal selesai ikut terkirim', (
      tester,
    ) async {
      final backend = FakeBackend();
      await openFormFromCard(tester, backend);
      await fillRequired(tester);
      await tester.enterText(
        field('URL Thumbnail'),
        'https://example.com/a.png',
      );
      await pickToday(tester, 'Tanggal Selesai');

      await tester.tap(find.text('Full-Time'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Research').last);
      await tester.pumpAndSettle();
      await save(tester);

      final body = postedBody(backend);
      expect(body['category'], 'research');
      expect(body['thumbnail'], 'https://example.com/a.png');
      final endedAt = DateTime.parse(body['ended_at'] as String);
      expect(endedAt.isUtc, isTrue);
      expect(formatDate(endedAt.toLocal()), formatDate(DateTime.now()));

      expect(find.text('Kategori: Research'), findsOneWidget);
      expect(
        find.text('Selesai: ${formatDate(DateTime.now())}'),
        findsOneWidget,
      );
    });

    testWidgets('Tambah Lagi menutup dialog dan mereset form', (tester) async {
      await openFormFromCard(tester, FakeBackend());
      await fillRequired(tester);
      await save(tester);

      await tester.tap(find.text('Tambah Lagi'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Fotografer Lepas'), findsNothing);
      expect(find.byType(ExperienceFormPage), findsOneWidget);
    });

    testWidgets('Lihat Daftar membuka daftar dengan entri yang baru dibuat', (
      tester,
    ) async {
      await openFormFromCard(tester, FakeBackend());
      await fillRequired(tester);
      await save(tester);

      await tester.tap(find.text('Lihat Daftar'));
      await tester.pumpAndSettle();

      expect(find.byType(ExperienceListScreen), findsOneWidget);
      expect(find.byType(ExperienceFormPage), findsNothing);
      expect(find.text('Fotografer Lepas'), findsOneWidget);
      expect(find.text('Magang Backend'), findsOneWidget);
    });

    testWidgets('401 mengeluarkan sesi dan meminta login ulang', (
      tester,
    ) async {
      final backend = FakeBackend();
      await openFormFromCard(tester, backend);
      await fillRequired(tester);
      backend.acceptedToken = 'token-lain';

      await save(tester);

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(authOf(tester).isLoggedIn, isFalse);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('403 menampilkan SnackBar dan sesi tetap aktif', (
      tester,
    ) async {
      final backend = FakeBackend()..createStatus = 403;
      await openFormFromCard(tester, backend);
      await fillRequired(tester);
      await save(tester);

      expect(
        find.text('Akun ini tidak punya izin untuk aksi tersebut.'),
        findsOneWidget,
      );
      expect(authOf(tester).isLoggedIn, isTrue);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('server error 500 tidak menampilkan body mentah', (
      tester,
    ) async {
      final backend = FakeBackend()..createStatus = 500;
      await openFormFromCard(tester, backend);
      await fillRequired(tester);
      await save(tester);

      expect(find.textContaining('kode 500'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  testWidgets('tanggal selesai bisa dihapus lewat ikon clear', (tester) async {
    await openFormFromCard(tester, FakeBackend());
    await pickToday(tester, 'Tanggal Selesai');
    expect(find.text(formatDate(DateTime.now())), findsOneWidget);

    await tester.tap(find.byTooltip('Hapus tanggal selesai'));
    await tester.pumpAndSettle();
    expect(find.text(formatDate(DateTime.now())), findsNothing);
  });

  testWidgets('tombol Simpan tetap terjangkau di layar sempit', (tester) async {
    await openFormFromCard(tester, FakeBackend(), size: const Size(320, 480));
    expect(tester.takeException(), isNull);

    await fillRequired(tester);
    await save(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsOneWidget);
  });
}
