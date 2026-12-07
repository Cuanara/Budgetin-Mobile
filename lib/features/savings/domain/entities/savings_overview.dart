import 'savings_target.dart';

class SavingsOverview {
  const SavingsOverview({required this.balance, required this.targets});

  /// Saldo tersedia (dompet) yang bisa disetorkan.
  final int balance;
  final List<SavingsTarget> targets;
}