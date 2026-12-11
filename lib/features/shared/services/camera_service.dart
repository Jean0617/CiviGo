import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// El usuario no otorgó (o bloqueó) el permiso de la cámara.
class CameraPermissionException implements Exception {
  const CameraPermissionException();
}

class CameraService {

  CameraService._();

  static final CameraService instance = CameraService._();

  final ImagePicker _picker = ImagePicker();

  /// Abrir cámara y retornar imagen
  Future<XFile?> takePhoto(BuildContext context) async {

    try {

      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        preferredCameraDevice: CameraDevice.rear,
      );

      /// Usuario canceló
      if (photo == null) {
        return null;
      }

      return photo;

    } on PlatformException catch (e) {

      // image_picker reporta 'camera_access_denied' / 'camera_access_restricted'
      if (e.code.contains('camera_access')) {
        throw const CameraPermissionException();
      }

      debugPrint('Error tomando foto: $e');
      _showCameraError(context);
      return null;

    } catch (e) {

      debugPrint('Error tomando foto: $e');
      _showCameraError(context);
      return null;
    }
  }

  void _showCameraError(BuildContext context) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Colors.black,
        content: Text(
          'No fue posible abrir la cámara.',
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}