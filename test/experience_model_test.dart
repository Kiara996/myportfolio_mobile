import 'package:flutter_test/flutter_test.dart';
import 'package:myportofolio_mobile/models/experience.dart';

import 'support/fake_backend.dart';

void main() {
  group('Experience.fromJson', () {
    test('memetakan kunci snake_case dan tanggal dari DRF', () {
      final experience = Experience.fromJson(
        experienceJson(endedAt: '2026-06-30T17:00:00+07:00'),
      );

      expect(experience.id, 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa');
      expect(experience.category, 'internship');
      expect(experience.categoryLabel, 'Internship');
      expect(experience.startedAt, DateTime.utc(2026, 1, 5, 2));
      expect(experience.endedAt, DateTime.utc(2026, 6, 30, 10));
      expect(experience.isOngoing, isFalse);
      expect(experience.statusLabel, 'Selesai');
      expect(experience.starCount, 1);
      expect(experience.starredByNames, 'owner');
    });

    test('ended_at kosong berarti masih berlangsung', () {
      final experience = Experience.fromJson(experienceJson());

      expect(experience.endedAt, isNull);
      expect(experience.isOngoing, isTrue);
      expect(experience.statusLabel, 'Sedang berlangsung');
    });

    test('field null atau hilang memakai nilai bawaan', () {
      final json = experienceJson()
        ..remove('star_count')
        ..remove('category_display')
        ..remove('status_display')
        ..remove('is_ongoing');
      final experience = Experience.fromJson(json);

      expect(experience.hasThumbnail, isFalse);
      expect(experience.starCount, 0);
      expect(experience.categoryLabel, 'Internship');
      expect(experience.statusLabel, 'Sedang berlangsung');
    });

    test('label kategori jatuh ke kode kalau pilihannya tidak dikenal', () {
      final experience = Experience.fromJson(
        experienceJson()
          ..['category'] = 'magang-luar'
          ..remove('category_display'),
      );

      expect(experience.categoryLabel, 'magang-luar');
    });
  });

  group('Experience.toJson', () {
    test('tidak mengirim field read-only dan membuang nilai null', () {
      final json = Experience.fromJson(experienceJson()).toJson();

      expect(json, {
        'title': 'Magang Backend',
        'description': 'Membuat REST API untuk aplikasi internal.',
        'category': 'internship',
      });
    });

    test('thumbnail dan ended_at dikirim dalam ISO 8601 UTC', () {
      final json = Experience(
        title: 'Riset',
        description: 'Asisten riset',
        category: 'research',
        thumbnail: 'https://example.com/a.png',
        endedAt: DateTime.utc(2026, 3, 1, 5),
      ).toJson();

      expect(json['category'], 'research');
      expect(json['thumbnail'], 'https://example.com/a.png');
      expect(json['ended_at'], '2026-03-01T05:00:00.000Z');
    });
  });
}
