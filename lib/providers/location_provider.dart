import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class LocationModel {
  final double latitude;
  final double longitude;
  final double? altitude;
  final double? accuracy;
  final double? speed;
  final DateTime timestamp;
  String? address;

  LocationModel({
    required this.latitude,
    required this.longitude,
    this.altitude,
    this.accuracy,
    this.speed,
    required this.timestamp,
    this.address,
  });

  String get formattedCoordinates =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  String get accuracyText =>
      accuracy != null ? '±${accuracy!.toStringAsFixed(0)}m' : 'Bilinmiyor';
}

enum LocationStatus { idle, loading, success, denied, error }

class LocationProvider extends ChangeNotifier {
  LocationModel? _currentLocation;
  LocationStatus _status = LocationStatus.idle;
  String? _errorMessage;
  bool _isTracking = false;

  LocationModel? get currentLocation => _currentLocation;
  LocationStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isTracking => _isTracking;
  bool get hasLocation => _currentLocation != null;

  // Get current location
  Future<bool> getCurrentLocation() async {
    _status = LocationStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      // Check location services
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _status = LocationStatus.error;
        _errorMessage = 'Konum servisleri kapalı. Lütfen açın.';
        notifyListeners();
        return false;
      }

      // Check/request permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _status = LocationStatus.denied;
          _errorMessage = 'Konum izni reddedildi.';
          notifyListeners();
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _status = LocationStatus.denied;
        _errorMessage = 'Konum izni kalıcı olarak reddedildi. Ayarlardan açın.';
        notifyListeners();
        return false;
      }

      // Get position
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      _currentLocation = LocationModel(
        latitude: position.latitude,
        longitude: position.longitude,
        altitude: position.altitude,
        accuracy: position.accuracy,
        speed: position.speed,
        timestamp: position.timestamp,
      );

      _status = LocationStatus.success;
      notifyListeners();
      return true;
    } catch (e) {
      _status = LocationStatus.error;
      if (e is LocationServiceDisabledException) {
        _errorMessage = 'Konum servisi devre dışı.';
      } else if (e is PermissionDeniedException) {
        _errorMessage = 'Konum izni reddedildi.';
      } else {
        _errorMessage = 'Konum alınamadı: ${e.toString()}';
      }
      notifyListeners();
      return false;
    }
  }

  // Open location settings
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  // Open app settings for permissions
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  void clearLocation() {
    _currentLocation = null;
    _status = LocationStatus.idle;
    _errorMessage = null;
    notifyListeners();
  }
}