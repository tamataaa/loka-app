import 'package:flutter/foundation.dart';

import 'package:loka/features/explore/domain/cafe_spot.dart';

@immutable
class CafeReportInput {
  const CafeReportInput({
    required this.cafeId,
    this.wifiDownMbps,
    this.wifiUpMbps,
    this.outletAvailability,
    this.noiseLevel,
    this.ispName,
    this.note,
  });

  final String cafeId;
  final double? wifiDownMbps;
  final double? wifiUpMbps;
  final OutletAvailability? outletAvailability;
  final NoiseLevel? noiseLevel;
  final String? ispName;
  final String? note;

  bool get hasAnySignal {
    final hasNote = note != null && note!.trim().isNotEmpty;
    return wifiDownMbps != null ||
        wifiUpMbps != null ||
        outletAvailability != null ||
        noiseLevel != null ||
        hasNote;
  }
}
