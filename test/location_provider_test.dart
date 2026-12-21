import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loka/features/explore/presentation/providers/location_provider.dart';

class _FakeLocationNotifier extends LocationNotifier {
  @override
  UserLocationState build() => const UserLocationState(
    latitude: -6.99321,
    longitude: 110.42031,
    label: 'GPS Aktif (±8 m)',
    isLiveGps: true,
    accuracyMeters: 8,
  );

  void emit(UserLocationState next) {
    state = next;
  }
}

void main() {
  test(
    'cafeQueryAnchorProvider stays stable on small GPS jitter and updates on real movement',
    () {
      late _FakeLocationNotifier notifier;
      final container = ProviderContainer(
        overrides: [
          locationProvider.overrideWith(() {
            notifier = _FakeLocationNotifier();
            return notifier;
          }),
        ],
      );
      addTearDown(container.dispose);

      final initialAnchor = container.read(cafeQueryAnchorProvider);
      expect(initialAnchor.latitude, -6.993);
      expect(initialAnchor.longitude, 110.420);
      expect(initialAnchor.isLiveGps, isTrue);

      // Small ~20 m jitter stays inside the same ~110 m anchor cell
      notifier.emit(
        const UserLocationState(
          latitude: -6.99335,
          longitude: 110.42042,
          label: 'GPS Aktif (±6 m)',
          isLiveGps: true,
          accuracyMeters: 6,
        ),
      );
      final jitterAnchor = container.read(cafeQueryAnchorProvider);
      expect(jitterAnchor, initialAnchor);

      // Moving > 200 m updates the query anchor
      notifier.emit(
        const UserLocationState(
          latitude: -6.99620,
          longitude: 110.42310,
          label: 'GPS Aktif (±5 m)',
          isLiveGps: true,
          accuracyMeters: 5,
        ),
      );
      final movedAnchor = container.read(cafeQueryAnchorProvider);
      expect(movedAnchor.latitude, -6.996);
      expect(movedAnchor.longitude, 110.423);
    },
  );
}
