import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/hazard_type.dart';
import 'hazard_provider.dart';

class UserStats {
  final int rank;
  final int reports;
  final int confirms;
  final int points;
  final Map<HazardType, int> reportBreakdown;

  const UserStats({
    required this.rank,
    required this.reports,
    required this.confirms,
    required this.points,
    required this.reportBreakdown,
  });
}

final userStatsProvider = FutureProvider<UserStats>((ref) async {
  final api = ref.watch(apiServiceProvider);
  return await api.fetchUserProfile();
});


