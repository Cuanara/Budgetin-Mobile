enum NotificationPreference {
  delayEnded,
  dayBefore,
  balanceEnough,
  transactionSuccess,
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.occupation,
    this.phoneNumber,
    this.photoUrl,
    this.joinedAt,
    required this.preferences,
  });

  final String id;
  final String name;
  final String email;
  final String? occupation;
  final String? phoneNumber;
  final String? photoUrl;
  final DateTime? joinedAt;
  final Map<NotificationPreference, bool> preferences;

  String get initial => name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

  bool isEnabled(NotificationPreference p) => preferences[p] ?? false;

  UserProfile copyWithPreference(NotificationPreference p, bool value) {
    return UserProfile(
      id: id,
      name: name,
      email: email,
      occupation: occupation,
      phoneNumber: phoneNumber,
      photoUrl: photoUrl,
      joinedAt: joinedAt,
      preferences: {...preferences, p: value},
    );
  }

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? occupation,
    String? phoneNumber,
    String? photoUrl,
    DateTime? joinedAt,
    Map<NotificationPreference, bool>? preferences,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      occupation: occupation ?? this.occupation,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      photoUrl: photoUrl ?? this.photoUrl,
      joinedAt: joinedAt ?? this.joinedAt,
      preferences: preferences ?? this.preferences,
    );
  }
}