import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../core/constants/cajamarca.dart';

class UserLocationState {
  const UserLocationState({
    required this.position,
    required this.isRealGps,
    required this.label,
    this.statusMessage,
  });

  final LatLng position;
  final bool isRealGps;
  final String label;
  final String? statusMessage;

  static const UserLocationState fallback = UserLocationState(
    position: kCajamarcaCenter,
    isRealGps: false,
    label: 'Plaza de Armas (referencia)',
  );
}

class LocationService {
  // Bounding box de Cajamarca y distrito de Los Baños del Inca / Aeropuerto
  static const double _minLat = -7.35;
  static const double _maxLat = -6.95;
  static const double _minLng = -78.70;
  static const double _maxLng = -78.30;

  bool _isInsideCajamarca(LatLng pos) {
    return pos.latitude >= _minLat &&
        pos.latitude <= _maxLat &&
        pos.longitude >= _minLng &&
        pos.longitude <= _maxLng;
  }

  Future<UserLocationState> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const UserLocationState(
          position: kCajamarcaCenter,
          isRealGps: false,
          label: 'Plaza de Armas (GPS desactivado)',
          statusMessage: 'Activa el GPS para usar tu ubicación real.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const UserLocationState(
          position: kCajamarcaCenter,
          isRealGps: false,
          label: 'Plaza de Armas (sin permiso GPS)',
          statusMessage: 'Permiso de ubicación denegado.',
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );

      final latLng = LatLng(pos.latitude, pos.longitude);
      if (!_isInsideCajamarca(latLng)) {
        return const UserLocationState(
          position: kCajamarcaCenter,
          isRealGps: false,
          label: 'Plaza de Armas (fuera de Cajamarca)',
          statusMessage:
              'Tu GPS está fuera de Cajamarca. Usando el centro como referencia.',
        );
      }

      return UserLocationState(
        position: latLng,
        isRealGps: true,
        label: 'Tu ubicación actual',
      );
    } catch (_) {
      return UserLocationState.fallback;
    }
  }
}
