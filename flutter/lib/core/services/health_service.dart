import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

/// Thin wrapper around the health package — reads step count and active minutes
/// from Health Connect (Android) and HealthKit (iOS). All methods return 0 on
/// web or when the platform returns an error; callers never see exceptions.
class HealthService {
  static final HealthService _instance = HealthService._();
  factory HealthService() => _instance;
  HealthService._();

  static const _readTypes = [
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
  ];

  bool _configured = false;

  Future<void> _configure() async {
    if (_configured) return;
    await Health().configure();
    _configured = true;
  }

  /// Request read authorization. Returns true when granted.
  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    try {
      await _configure();
      return await Health().requestAuthorization(
        _readTypes,
        permissions: _readTypes.map((_) => HealthDataAccess.READ).toList(),
      );
    } catch (_) {
      return false;
    }
  }

  /// Returns true if read authorization was previously granted.
  Future<bool> hasPermission() async {
    if (kIsWeb) return false;
    try {
      await _configure();
      final status = await Health().hasPermissions(_readTypes);
      return status == true;
    } catch (_) {
      return false;
    }
  }

  /// Total steps taken today, midnight → now. Returns 0 on failure.
  Future<int> fetchTodaySteps() async {
    if (kIsWeb) return 0;
    try {
      await _configure();
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);
      return await Health().getTotalStepsInInterval(midnight, now) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Active energy burned today in kilocalories. Returns 0 on failure.
  Future<double> fetchTodayActiveCalories() async {
    if (kIsWeb) return 0;
    try {
      await _configure();
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);
      final points = await Health().getHealthDataFromTypes(
        types: [HealthDataType.ACTIVE_ENERGY_BURNED],
        startTime: midnight,
        endTime: now,
      );
      final clean = Health().removeDuplicates(points);
      return clean.fold<double>(0, (sum, p) {
        final v = p.value;
        return sum + (v is NumericHealthValue ? v.numericValue.toDouble() : 0);
      });
    } catch (_) {
      return 0;
    }
  }
}
