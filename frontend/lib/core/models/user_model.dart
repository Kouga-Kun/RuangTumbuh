class ParentProfileModel {
  final String relationshipType;
  final String? phone;
  final String? city;
  final String? province;
  final bool hasPin;
  final Map<String, dynamic> notificationPreferences;
  final Map<String, dynamic> privacyPreferences;

  const ParentProfileModel({
    this.relationshipType = 'orang_tua',
    this.phone,
    this.city,
    this.province,
    this.hasPin = false,
    this.notificationPreferences = const {},
    this.privacyPreferences = const {},
  });

  factory ParentProfileModel.fromJson(Map<String, dynamic> json) {
    return ParentProfileModel(
      relationshipType: json['relationship_type']?.toString() ?? 'orang_tua',
      phone: json['phone']?.toString(),
      city: json['city']?.toString(),
      province: json['province']?.toString(),
      hasPin: json['has_pin'] == true,
      notificationPreferences: json['notification_preferences'] is Map<String, dynamic>
          ? json['notification_preferences'] as Map<String, dynamic>
          : const {},
      privacyPreferences: json['privacy_preferences'] is Map<String, dynamic>
          ? json['privacy_preferences'] as Map<String, dynamic>
          : const {},
    );
  }
}

class ChildProfileModel {
  final int id;
  final String nickname;
  final String? fullName;
  final int gradeLevel;
  final String gradeBand;
  final String? schoolName;
  final String avatarCode;
  final String themeColor;
  final bool audioEnabled;
  final int totalStars;

  const ChildProfileModel({
    required this.id,
    required this.nickname,
    this.fullName,
    required this.gradeLevel,
    required this.gradeBand,
    this.schoolName,
    this.avatarCode = 'astronaut',
    this.themeColor = 'sky',
    this.audioEnabled = true,
    this.totalStars = 0,
  });

  bool get isLowerGrade => gradeBand == '1-2';
  bool get isMiddleGrade => gradeBand == '3-4';
  bool get isUpperGrade => gradeBand == '5-6';

  factory ChildProfileModel.fromJson(Map<String, dynamic> json) {
    final grade = json['grade_level'] is num
        ? (json['grade_level'] as num).toInt()
        : int.tryParse(json['grade_level']?.toString() ?? '1') ?? 1;
    return ChildProfileModel(
      id: (json['id'] as num).toInt(),
      nickname: json['nickname']?.toString() ?? 'Anak',
      fullName: json['full_name']?.toString(),
      gradeLevel: grade,
      gradeBand: json['grade_band']?.toString() ?? (grade <= 2 ? '1-2' : (grade <= 4 ? '3-4' : '5-6')),
      schoolName: json['school_name']?.toString(),
      avatarCode: json['avatar_code']?.toString() ?? 'astronaut',
      themeColor: json['theme_color']?.toString() ?? 'sky',
      audioEnabled: json['audio_enabled'] != false,
      totalStars: json['total_stars'] is num ? (json['total_stars'] as num).toInt() : 0,
    );
  }
}

class UserModel {
  final int id;
  final String name;
  final String email;
  final String role;
  final String status;
  final String? avatarUrl;
  final String? lastLoginAt;
  final String? createdAt;
  final ParentProfileModel? parentProfile;
  final List<ChildProfileModel> children;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.avatarUrl,
    this.lastLoginAt,
    this.createdAt,
    this.parentProfile,
    this.children = const [],
  });

  bool get isAdmin => role == 'admin';
  bool get isParent => role == 'parent';

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'MF';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawChildren = json['children'];
    final childrenList = rawChildren is List
        ? rawChildren.whereType<Map<String, dynamic>>().map(ChildProfileModel.fromJson).toList()
        : <ChildProfileModel>[];

    return UserModel(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'parent',
      status: json['status']?.toString() ?? 'active',
      avatarUrl: json['avatar_url']?.toString(),
      lastLoginAt: json['last_login_at']?.toString(),
      createdAt: json['created_at']?.toString(),
      parentProfile: json['parent_profile'] is Map<String, dynamic>
          ? ParentProfileModel.fromJson(json['parent_profile'] as Map<String, dynamic>)
          : null,
      children: childrenList,
    );
  }
}
