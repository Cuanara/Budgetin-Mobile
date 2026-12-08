/// Menyimpan password yang diketik saat login, HANYA di memori (RAM).
/// Tidak pernah ditulis ke penyimpanan, dan dihapus saat logout atau
/// aplikasi ditutup. Dipakai kolom Password di halaman Profil.
class SessionPassword {
  SessionPassword._();

  static String? _value;

  static String? get value => _value;

  static bool get isAvailable => _value != null && _value!.isNotEmpty;

  static void save(String password) => _value = password;

  static void clear() => _value = null;
}