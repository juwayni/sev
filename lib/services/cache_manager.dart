import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class SevgilimCacheManager {
  static const _cacheKey = 'sevgilimCacheManager';

  static final CacheManager instance = CacheManager(
    Config(
      _cacheKey,
      stalePeriod: const Duration(days: 15),
      maxNrOfCacheObjects: 1000,
    ),
  );
}
