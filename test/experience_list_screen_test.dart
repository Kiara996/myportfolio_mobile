import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:myportofolio_mobile/screens/experience_detail_screen.dart';
import 'package:myportofolio_mobile/screens/experience_list_screen.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/utils/date_format.dart';

import 'support/fake_backend.dart';

const _listPath = '/api/v1/experiences/';
const _id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';

Future<void> openList(WidgetTester tester, FakeBackend backend) async {
  await pumpApp(tester, backend);
  await tester.ensureVisible(find.text('Lihat Pengalaman'));
  await tester.tap(find.text('Lihat Pengalaman'));
  await tester.pumpAndSettle();
}

Future<void> openDetail(WidgetTester tester, FakeBackend backend) async {
  await openList(tester, backend);
  await tester.tap(find.text('Magang Backend'));
  await tester.pumpAndSettle();
}

int listCalls(FakeBackend backend) => backend.requests
    .where((r) => r.method == 'GET' && r.url.path == _listPath)
    .length;

void main() {
  group('daftar', () {
    testWidgets('menampilkan indikator loading lalu daftar pengalaman', (
      tester,
    ) async {
      final backend = FakeBackend(
        experiences: [
          experienceJson(title: 'Magang Backend'),
          experienceJson(
            id: 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
            title: 'Asisten Riset',
          ),
        ],
      )..gate = Completer<void>();
      await pumpApp(tester, backend);
      await tester.ensureVisible(find.text('Lihat Pengalaman'));
      await tester.tap(find.text('Lihat Pengalaman'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      backend.gate!.complete();
      await tester.pumpAndSettle();

      expect(find.byType(ExperienceListScreen), findsOneWidget);
      expect(find.text('Magang Backend'), findsOneWidget);
      expect(find.text('Asisten Riset'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets(
      'bisa dibuka tanpa login dan tidak request ulang saat rebuild',
      (tester) async {
        final backend = FakeBackend();
        await openList(tester, backend);

        expect(authOf(tester).isLoggedIn, isFalse);
        expect(
          backend.requests.first.headers.containsKey('Authorization'),
          isFalse,
        );

        await tester.pump();
        await tester.pump();
        expect(listCalls(backend), 1);
      },
    );

    testWidgets('tiap item menampilkan kategori dan status', (tester) async {
      await openList(tester, FakeBackend());

      expect(
        find.textContaining('Internship | Sedang berlangsung'),
        findsOneWidget,
      );
    });

    testWidgets('daftar kosong menampilkan pesan dan tetap bisa di-refresh', (
      tester,
    ) async {
      final backend = FakeBackend(experiences: []);
      await openList(tester, backend);

      expect(find.text('Belum ada pengalaman.'), findsOneWidget);

      backend.experiences = [experienceJson(title: 'Baru Muncul')];
      await tester.fling(
        find.byType(Scrollable).first,
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('Baru Muncul'), findsOneWidget);
      expect(listCalls(backend), 2);
    });

    testWidgets('error menampilkan pesan ramah dan tombol coba lagi', (
      tester,
    ) async {
      final backend = FakeBackend()..listStatus = 500;
      await openList(tester, backend);

      expect(find.textContaining('Gagal memuat pengalaman'), findsOneWidget);
      expect(find.textContaining('kode 500'), findsOneWidget);

      backend.listStatus = null;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Magang Backend'), findsOneWidget);
    });

    testWidgets('drawer membuka daftar Pengalaman', (tester) async {
      await pumpApp(tester, FakeBackend());

      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Experiences'));
      await tester.pumpAndSettle();

      expect(find.byType(ExperienceListScreen), findsOneWidget);
    });
  });

  group('detail', () {
    testWidgets('menampilkan semua field dan menyembunyikan gambar kosong', (
      tester,
    ) async {
      await openDetail(tester, FakeBackend());

      expect(find.byType(ExperienceDetailScreen), findsOneWidget);
      expect(
        find.text('Membuat REST API untuk aplikasi internal.'),
        findsOneWidget,
      );
      expect(find.text('Internship'), findsOneWidget);
      expect(find.text('Sedang berlangsung'), findsOneWidget);
      expect(
        find.text(formatDate(DateTime.utc(2026, 1, 5, 2).toLocal())),
        findsOneWidget,
      );
      expect(find.text('owner'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('menampilkan thumbnail dan tanggal selesai bila ada', (
      tester,
    ) async {
      final backend = FakeBackend(
        experiences: [
          experienceJson(
            thumbnail: 'https://example.com/a.png',
            endedAt: '2026-06-30T12:00:00+07:00',
          ),
        ],
      );
      await openDetail(tester, backend);

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Selesai'), findsNWidgets(2));
      expect(
        find.text(formatDate(DateTime.utc(2026, 6, 30, 5).toLocal())),
        findsOneWidget,
      );
    });

    testWidgets('tombol hapus tidak tampil sebelum login', (tester) async {
      await openDetail(tester, FakeBackend());

      expect(find.byTooltip('Hapus pengalaman'), findsNothing);
    });
  });

  group('hapus', () {
    Future<void> openDetailLoggedIn(
      WidgetTester tester,
      FakeBackend backend,
    ) async {
      await pumpApp(tester, backend);
      await signIn(tester);
      await tester.ensureVisible(find.text('Lihat Pengalaman'));
      await tester.tap(find.text('Lihat Pengalaman'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Magang Backend'));
      await tester.pumpAndSettle();
    }

    testWidgets('konfirmasi lalu entri hilang dari daftar', (tester) async {
      final backend = FakeBackend();
      await openDetailLoggedIn(tester, backend);

      await tester.tap(find.byTooltip('Hapus pengalaman'));
      await tester.pumpAndSettle();
      expect(
        find.text('Yakin ingin menghapus "Magang Backend"?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      final request = backend.lastRequestTo(
        '$_listPath$_id/',
        method: 'DELETE',
      )!;
      expect(request.headers['Authorization'], 'Token $validToken');
      expect(find.byType(ExperienceListScreen), findsOneWidget);
      expect(find.byType(ExperienceDetailScreen), findsNothing);
      expect(find.text('Belum ada pengalaman.'), findsOneWidget);
      expect(find.text('Pengalaman dihapus.'), findsOneWidget);
    });

    testWidgets('batal pada konfirmasi tidak mengirim request', (tester) async {
      final backend = FakeBackend();
      await openDetailLoggedIn(tester, backend);

      await tester.tap(find.byTooltip('Hapus pengalaman'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(
        backend.lastRequestTo('$_listPath$_id/', method: 'DELETE'),
        isNull,
      );
      expect(find.byType(ExperienceDetailScreen), findsOneWidget);
    });

    testWidgets('403 menampilkan SnackBar dan tetap di halaman detail', (
      tester,
    ) async {
      final backend = FakeBackend()..deleteStatus = 403;
      await openDetailLoggedIn(tester, backend);

      await tester.tap(find.byTooltip('Hapus pengalaman'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(
        find.text('Akun ini tidak punya izin untuk aksi tersebut.'),
        findsOneWidget,
      );
      expect(find.byType(ExperienceDetailScreen), findsOneWidget);
      expect(authOf(tester).isLoggedIn, isTrue);
    });

    testWidgets('401 mengeluarkan sesi dan meminta login ulang', (
      tester,
    ) async {
      final backend = FakeBackend();
      await openDetailLoggedIn(tester, backend);
      backend.acceptedToken = 'token-lain';

      await tester.tap(find.byTooltip('Hapus pengalaman'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(authOf(tester).isLoggedIn, isFalse);
    });
  });
}
