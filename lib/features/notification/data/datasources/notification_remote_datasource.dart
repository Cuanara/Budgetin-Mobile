import '../../domain/entities/app_notification.dart';

abstract class NotificationRemoteDataSource {
  Future<List<AppNotification>> getNotifications();
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead();
  Future<void> deleteNotification(String id);
}

/// Data contoh sampai endpoint notifikasi tersedia.
class NotificationMockDataSource implements NotificationRemoteDataSource {
  List<AppNotification> _items = _seed();

  static List<AppNotification> _seed() {
    final now = DateTime.now();
    DateTime at(int daysAgo, int hour, int minute) {
      final d = now.subtract(Duration(days: daysAgo));
      return DateTime(d.year, d.month, d.day, hour, minute);
    }

    return [
      AppNotification(
        id: '1',
        kind: NotificationKind.delayEnded,
        title: 'Masa Tunda Berakhir',
        message:
            'Masa tunda untuk “Headphone Nirkabel” sudah habis nih, kira kira kamu jadi tetap mau beli ga nih?',
        createdAt: at(0, 10, 24),
      ),
      AppNotification(
        id: '2',
        kind: NotificationKind.balanceEnough,
        title: 'Saldo Sudah Cukup',
        message:
            'Saldo kamu udah cukup nih buat checkout “Sepatu Lari”. Checkout sekarang!',
        createdAt: at(1, 18, 0),
      ),
      AppNotification(
        id: '3',
        kind: NotificationKind.dayBeforeReminder,
        title: 'Pengingat Masa Tunda',
        message:
            'Masa tunda buat check out “Tas Ransel” sisa 1 hari lagi nih. Masih ada waktu buat mikir lagi.',
        createdAt: at(1, 9, 0),
        isRead: true,
      ),
      AppNotification(
        id: '4',
        kind: NotificationKind.transactionSuccess,
        title: 'Transaksi Berhasil',
        message:
            'Pemasukan Rp. 100.000 ( Bonus Januari ) sudah ditambahkan ke Budget bulanan. Saldo budget bulanan sudah diperbarui.',
        createdAt: at(2, 8, 30),
        isRead: true,
      ),
      AppNotification(
        id: '5',
        kind: NotificationKind.budgetWarning,
        title: 'Budget Makan Hampir Habis',
        message:
            'Pengeluaran kategori Makan sudah 80% dari budget bulan ini. Yuk, lebih hemat di sisa bulan ini.',
        createdAt: at(3, 19, 15),
        isRead: true,
      ),
      AppNotification(
        id: '6',
        kind: NotificationKind.transactionSuccess,
        title: 'Transaksi Berhasil',
        message:
            'Pengeluaran Rp. 15.000 ( Beli Boba ) sudah dicatat ke kategori Jajan.',
        createdAt: at(5, 16, 40),
        isRead: true,
      ),
      AppNotification(
        id: '7',
        kind: NotificationKind.delayStarted,
        title: 'Masa Tunda Dimulai',
        message:
            '“Tas Ransel” masuk wishlist dengan masa tunda 7 hari. Kami ingatkan lagi setelah masa tunda habis.',
        createdAt: at(8, 13, 5),
        isRead: true,
      ),
    ];
  }

  @override
  Future<List<AppNotification>> getNotifications() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return List.of(_items);
  }

  @override
  Future<void> markAsRead(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    _items = [
      for (final n in _items) n.id == id ? n.copyWith(isRead: true) : n,
    ];
  }

  @override
  Future<void> markAllAsRead() async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    _items = [for (final n in _items) n.copyWith(isRead: true)];
  }

  @override
  Future<void> deleteNotification(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    _items = _items.where((n) => n.id != id).toList();
  }
}