import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

enum ReviewPhotoSource { camera, gallery }

enum MediaPermissionResult { granted, denied, permanentlyDenied }

@immutable
class PickedReviewPhoto {
  const PickedReviewPhoto({
    required this.bytes,
    required this.fileName,
    this.localPath,
  });

  final Uint8List bytes;
  final String fileName;
  final String? localPath;
}

abstract class ReviewPhotoPickerService {
  Future<MediaPermissionResult> requestPermission(ReviewPhotoSource source);

  Future<PickedReviewPhoto?> pickPhoto(ReviewPhotoSource source);

  Future<bool> openSettings();
}

class DeviceReviewPhotoPickerService implements ReviewPhotoPickerService {
  DeviceReviewPhotoPickerService([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  MediaPermissionResult _mapStatus(PermissionStatus status) {
    if (status.isGranted || status.isLimited) {
      return MediaPermissionResult.granted;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return MediaPermissionResult.permanentlyDenied;
    }
    return MediaPermissionResult.denied;
  }

  @override
  Future<MediaPermissionResult> requestPermission(
    ReviewPhotoSource source,
  ) async {
    if (kIsWeb) return MediaPermissionResult.granted;

    try {
      if (source == ReviewPhotoSource.camera) {
        final status = await Permission.camera.request();
        return _mapStatus(status);
      }

      final photoStatus = await Permission.photos.request();
      if (photoStatus.isGranted ||
          photoStatus.isLimited ||
          photoStatus.isPermanentlyDenied) {
        return _mapStatus(photoStatus);
      }

      if (defaultTargetPlatform == TargetPlatform.android) {
        final storageStatus = await Permission.storage.request();
        return _mapStatus(storageStatus);
      }

      return _mapStatus(photoStatus);
    } catch (_) {
      return MediaPermissionResult.denied;
    }
  }

  @override
  Future<PickedReviewPhoto?> pickPhoto(ReviewPhotoSource source) async {
    final xFile = await _picker.pickImage(
      source: source == ReviewPhotoSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 1280,
    );
    if (xFile == null) return null;

    final bytes = await xFile.readAsBytes();
    return PickedReviewPhoto(
      bytes: bytes,
      fileName: xFile.name,
      localPath: xFile.path,
    );
  }

  @override
  Future<bool> openSettings() => openAppSettings();
}

final reviewPhotoPickerServiceProvider = Provider<ReviewPhotoPickerService>(
  (ref) => DeviceReviewPhotoPickerService(),
);
