import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../config/route_config/route_paths.dart';
import '../../../shared/services/camera_service.dart';
import '../../../shared/services/location_service.dart';
import '../../../shared/widgets/popup/ui_popup.dart';
import '../../data/models/step1_state.dart';
import 'new_incident_provider.dart';

part 'step1_provider.g.dart';

@riverpod
class Step1 extends _$Step1 {
  
  @override
  Step1State build() => Step1State();

  void setAnimate(bool value) {
    state = state.copyWith(animate: value);
  }

  void setOpenCamera(bool value) {
    state = state.copyWith(isOpeningCamera: value);
  }

  Future<void> takePhotoFlow(
    BuildContext context,
    WidgetRef ref,
  ) async {

    setOpenCamera(true);

    try {

      // 1) Ubicación: se valida ANTES de abrir la cámara para no dejar avanzar sin ella
      final access = await ensureLocationAccess();

      if (access != LocationAccess.granted) {
        if (context.mounted) await _showLocationDialog(context, access);
        return;
      }

      // 2) Cámara
      XFile? result;

      try {
        result = await CameraService.instance.takePhoto(context);
      } on CameraPermissionException {
        if (context.mounted) await _showCameraDialog(context);
        return;
      }

      if (result == null || !context.mounted) return;

      // 3) Coordenadas
      final position = await getCurrentLocation();

      if (position == null) {
        if (context.mounted) {
          await uiPermissionDialog(
            context,
            title: 'No se pudo obtener tu ubicación',
            message: 'No fue posible determinar dónde estás. Verifica que el GPS esté activo y tengas buena señal, e inténtalo de nuevo.',
          );
        }
        return;
      }

      ref.read(newIncidentProvider.notifier)
        ..setLocation(LatLng(position.latitude, position.longitude))
        ..setImagePath(result.path);

      if(!context.mounted)return;

      final bool? repeatPhoto = await context.pushNamed<bool>(
        RoutePaths.photoPreview,
      );

      if (repeatPhoto == true && context.mounted) {
        await takePhotoFlow(context, ref);
      }

    } finally {
      // Siempre se libera el botón, incluso si algo falló o se canceló
      if (this.ref.mounted) setOpenCamera(false);
    }
  }

  Future<void> _showLocationDialog(BuildContext context, LocationAccess access) {

    final serviceOff = access == LocationAccess.serviceDisabled;

    return uiPermissionDialog(
      context,
      title: serviceOff ? 'GPS desactivado' : 'Permiso de ubicación requerido',
      message: serviceOff
        ? 'Para reportar una incidencia necesitamos tu ubicación. Activa el GPS del dispositivo y vuelve a intentarlo.'
        : kIsWeb
          ? 'No se otorgó el permiso de ubicación. Habilítalo desde el ícono de candado junto a la dirección del navegador y vuelve a intentarlo.'
          : 'No se otorgaron los permisos de ubicación. Los necesitamos para registrar dónde ocurrió la incidencia. Habilítalos en la configuración para continuar.',
      onOpenSettings: kIsWeb
        ? null
        : () async {
            if (serviceOff) {
              await Geolocator.openLocationSettings();
            } else {
              await Geolocator.openAppSettings();
            }
          },
    );
  }

  Future<void> _showCameraDialog(BuildContext context) {
    return uiPermissionDialog(
      context,
      title: 'Permiso de cámara requerido',
      message: kIsWeb
        ? 'No se otorgó el permiso de la cámara. Habilítalo desde el ícono de candado junto a la dirección del navegador y vuelve a intentarlo.'
        : 'No se otorgaron los permisos de la cámara. La necesitamos para tomar la evidencia del reporte. Habilítalos en la configuración para continuar.',
      onOpenSettings: kIsWeb ? null : () => Geolocator.openAppSettings(),
    );
  }
}
