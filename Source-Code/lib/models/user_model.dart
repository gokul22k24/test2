/// Authenticated user profile and display preferences.
class UserPreferences {
  const UserPreferences({
    this.pressureUnit = 'PSI',
    this.distanceUnit = 'km',
    this.pushEnabled = true,
    this.pressureCheckIntervalDays = 14,
  });

  final String pressureUnit;
  final String distanceUnit;
  final bool pushEnabled;
  final int pressureCheckIntervalDays;

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      pressureUnit: json['pressureUnit'] as String? ?? 'PSI',
      distanceUnit: json['distanceUnit'] as String? ?? 'km',
      pushEnabled: json['pushEnabled'] as bool? ?? true,
      pressureCheckIntervalDays:
          (json['pressureCheckIntervalDays'] as num?)?.toInt() ?? 14,
    );
  }

  Map<String, dynamic> toJson() => {
        'pressureUnit': pressureUnit,
        'distanceUnit': distanceUnit,
        'pushEnabled': pushEnabled,
        'pressureCheckIntervalDays': pressureCheckIntervalDays,
      };
}

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phoneNumber = '',
    this.profileImageUrl = '',
    this.createdAt,
    this.isVerified = false,
    this.role = 'user',
    this.preferences = const UserPreferences(),
  });

  final String id;
  final String name;
  final String email;
  final String phoneNumber;
  final String profileImageUrl;
  final DateTime? createdAt;
  final bool isVerified;
  final String role;
  final UserPreferences preferences;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final prefs = json['preferences'];
    final img = json['profileImage'];
    return UserModel(
      id: (json['id'] ?? json['_id'] ?? '') as String,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      profileImageUrl:
          img is Map<String, dynamic> ? (img['url'] as String? ?? '') : '',
      createdAt: json['createdAt'] is String
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      isVerified: json['isVerified'] as bool? ?? false,
      role: json['role'] as String? ?? 'user',
      preferences: prefs is Map<String, dynamic>
          ? UserPreferences.fromJson(prefs)
          : const UserPreferences(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phoneNumber': phoneNumber,
        'isVerified': isVerified,
        'role': role,
        'preferences': preferences.toJson(),
      };
}
