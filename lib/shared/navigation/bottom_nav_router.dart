import 'package:get/get.dart';

import '../../routes/app_routes.dart';

/// Urutan sama dengan AppBottomNav: Beranda, Wishlist, Budget, Tabungan, Riwayat.
void goToTab(int index, {required int current}) {
  if (index == current) return;

  const routes = <int, String>{
    0: AppRoutes.dashboard, // sesuaikan dengan nama rute Beranda kamu
    1: AppRoutes.wishlist,
    2: AppRoutes.budget,
    3: AppRoutes.savings,
    4: AppRoutes.history,
  };

  final route = routes[index];
  if (route == null) return; // TODO: Tabungan & Riwayat setelah halamannya ada
  Get.offNamed(route);
} 