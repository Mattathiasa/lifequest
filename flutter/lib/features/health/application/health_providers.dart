import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/health_service.dart';
import '../../settings/application/settings_controller.dart';

/// Today's step count — refreshed on demand via [ref.invalidate].
/// Returns 0 when health is disabled or on web.
final stepCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final healthEnabled = ref.watch(healthEnabledProvider);
  if (!healthEnabled || kIsWeb) return 0;
  return HealthService().fetchTodaySteps();
});
