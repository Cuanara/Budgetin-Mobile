enum NotificationKind {
  delayStarted,
  delayEnded,
  dayBeforeReminder,
  balanceEnough,
  transactionSuccess,
  budgetWarning,
  budgetRollover,
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.message,
    required this.createdAt,
    this.isRead = false,
    this.wishlistId,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String message;
  final DateTime createdAt;
  final bool isRead;

  /// Diisi untuk notifikasi yang terkait wishlist.
  final String? wishlistId;

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        kind: kind,
        title: title,
        message: message,
        createdAt: createdAt,
        isRead: isRead ?? this.isRead,
        wishlistId: wishlistId,
      );
}