import 'package:geolocator/geolocator.dart';

/// Resultado de verificar el acceso a la ubicación.
enum LocationAccess {
  granted,
  denied,          // el usuario rechazó el permiso
  deniedForever,   // bloqueado: solo se puede habilitar desde la configuración
  serviceDisabled, // el GPS del dispositivo está apagado
}

/// Verifica (y solicita si hace falta) el permiso de ubicación y que el GPS esté activo.
Future<LocationAccess> ensureLocationAccess() async {

  if (!await Geolocator.isLocationServiceEnabled()) {
    return LocationAccess.serviceDisabled;
  }

  var permission = await Geolocator.checkPermission();

  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }

  switch (permission) {
    case LocationPermission.deniedForever:
      return LocationAccess.deniedForever;
    case LocationPermission.denied:
    case LocationPermission.unableToDetermine:
      return LocationAccess.denied;
    case LocationPermission.whileInUse:
    case LocationPermission.always:
      return LocationAccess.granted;
  }
}

Future<Position?> getCurrentLocation() async {

  try {

    // Validar si el GPS del dispositivo está activo
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception(
        'Los servicios de ubicación están desactivados.',
      );
    }

    // Validar permisos actuales
    LocationPermission permission = await Geolocator.checkPermission();

    // Solicitar permisos si no existen
    if (permission == LocationPermission.denied) {

      permission = await Geolocator.requestPermission();

      if (permission == LocationPermission.denied) {
        throw Exception(
          'Permiso de ubicación denegado.',
        );
      }
    }

    /// Permisos bloqueados permanentemente
    if (permission == LocationPermission.deniedForever) {

      throw Exception(
        'El permiso de ubicación fue bloqueado permanentemente.',
      );
    }

    /// Obtener ubicación actual
    final Position position = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      ),
    );

    return position;

  } catch (e) {

    print(
      'Error obteniendo ubicación: $e',
    );

    return null;
  }
}