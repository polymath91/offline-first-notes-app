import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import 'achievement_models.dart';
import 'achievement_repository.dart';

final FutureProvider<AchievementRepository> achievementRepositoryProvider =
    FutureProvider<AchievementRepository>((Ref ref) async {
      final bootstrap = await ref.watch(appBootstrapProvider.future);
      return AchievementRepository(bootstrap.database.db);
    });

/// Rebuilt whenever the screen opens so stats reflect imports and restores.
final achievementOverviewProvider =
    FutureProvider.autoDispose<AchievementOverview>((Ref ref) async {
      final AchievementRepository repository = await ref.watch(
        achievementRepositoryProvider.future,
      );
      return repository.load();
    });
