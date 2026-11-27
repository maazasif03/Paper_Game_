// lib/features/home/viewmodel/home_viewmodel.dart
//
// Riverpod state provider for user statistics.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/storage/local_storage_service.dart';
import '../model/user_stats.dart';

final userStatsProvider =
    NotifierProvider<UserStatsNotifier, UserStats>(UserStatsNotifier.new);

class UserStatsNotifier extends Notifier<UserStats> {
  @override
  UserStats build() {
    final storage = LocalStorageService.instance;
    void onStorageChanged() {
      state = storage.currentStats;
    }

    storage.statsNotifier.addListener(onStorageChanged);
    ref.onDispose(() {
      storage.statsNotifier.removeListener(onStorageChanged);
    });

    storage.init().then((stats) {
      if (state != stats) {
        state = stats;
      }
    });

    return storage.currentStats;
  }
}

