import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core_providers.dart';

/// Tracks selected pressure/distance display & regional tread limits.
class UnitPreferences {
  const UnitPreferences({
    this.pressureUnit = 'PSI',
    this.distanceUnit = 'km',
    this.regionalMinTreadMm = 1.6,
  });

  final String pressureUnit;
  final String distanceUnit;
  final double regionalMinTreadMm;
}

class UnitPreferencesNotifier extends Notifier<UnitPreferences> {
  @override
  UnitPreferences build() {
    final storage = ref.watch(localStorageServiceProvider);
    return UnitPreferences(
      pressureUnit: storage.readPressureUnit(),
      distanceUnit: storage.readDistanceUnit(),
      regionalMinTreadMm: storage.readRegionalMinTreadMm(),
    );
  }

  Future<void> setPressureUnit(String unit) async {
    state = UnitPreferences(
      pressureUnit: unit,
      distanceUnit: state.distanceUnit,
      regionalMinTreadMm: state.regionalMinTreadMm,
    );
    await ref.read(localStorageServiceProvider).savePressureUnit(unit);
  }

  Future<void> setDistanceUnit(String unit) async {
    state = UnitPreferences(
      pressureUnit: state.pressureUnit,
      distanceUnit: unit,
      regionalMinTreadMm: state.regionalMinTreadMm,
    );
    await ref.read(localStorageServiceProvider).saveDistanceUnit(unit);
  }

  Future<void> setRegionalMinTreadMm(double mm) async {
    state = UnitPreferences(
      pressureUnit: state.pressureUnit,
      distanceUnit: state.distanceUnit,
      regionalMinTreadMm: mm,
    );
    await ref.read(localStorageServiceProvider).saveRegionalMinTreadMm(mm);
  }
}

final unitPreferencesProvider =
    NotifierProvider<UnitPreferencesNotifier, UnitPreferences>(
  UnitPreferencesNotifier.new,
);
