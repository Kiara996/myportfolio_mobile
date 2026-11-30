import 'package:json_annotation/json_annotation.dart';

part 'experience.g.dart';

/// Pilihan kategori, sama dengan EXPERIENCE_CHOICES di model Django.
const Map<String, String> experienceCategories = {
  'internship': 'Internship',
  'research': 'Research',
  'volunteer': 'Volunteer',
  'part-time': 'Part-Time',
  'full-time': 'Full-Time',
  'freelance': 'Freelance',
};

/// Pengalaman yang disinkronkan dengan ExperienceSerializer di Django.
/// Field read-only dari server tidak ikut dikirim saat POST.
@JsonSerializable(fieldRename: FieldRename.snake)
class Experience {
  const Experience({
    required this.title,
    required this.description,
    this.category = 'full-time',
    this.thumbnail,
    this.endedAt,
    this.id,
    this.startedAt,
    this.categoryDisplay = '',
    this.isOngoing = true,
    this.statusDisplay = '',
    this.starCount = 0,
    this.isStarred = false,
    this.starredByNames = '',
  });

  factory Experience.fromJson(Map<String, dynamic> json) =>
      _$ExperienceFromJson(json);

  @JsonKey(includeToJson: false)
  final String? id;
  final String title;
  final String description;
  @JsonKey(defaultValue: 'full-time')
  final String category;

  @JsonKey(includeIfNull: false)
  final String? thumbnail;

  @JsonKey(includeToJson: false)
  final DateTime? startedAt;

  @JsonKey(includeIfNull: false)
  final DateTime? endedAt;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String categoryDisplay;
  @JsonKey(includeToJson: false, defaultValue: true)
  final bool isOngoing;
  @JsonKey(includeToJson: false, defaultValue: '')
  final String statusDisplay;
  @JsonKey(includeToJson: false, defaultValue: 0)
  final int starCount;
  @JsonKey(includeToJson: false, defaultValue: false)
  final bool isStarred;
  @JsonKey(includeToJson: false, defaultValue: '')
  final String starredByNames;

  Map<String, dynamic> toJson() => _$ExperienceToJson(this);

  String get categoryLabel {
    if (categoryDisplay.isNotEmpty) return categoryDisplay;
    return experienceCategories[category] ?? category;
  }

  String get statusLabel {
    if (statusDisplay.isNotEmpty) return statusDisplay;
    return isOngoing ? 'Sedang berlangsung' : 'Selesai';
  }

  bool get hasThumbnail => (thumbnail ?? '').isNotEmpty;
}
