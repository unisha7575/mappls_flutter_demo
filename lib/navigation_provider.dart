
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:geolocator/geolocator.dart';
import 'package:mappls_gl/mappls_gl.dart';

import 'mappls_repository.dart';


class NavigationProvider extends ChangeNotifier {

  final MapplsRepository _repository;

  NavigationProvider(this._repository);

  // ==========================================
  // LOCATION VARIABLES
  // ==========================================

  LatLng? _origin;
  LatLng? _destination;

  String _originName = 'Current Location';
  String _destinationName = '';

  LatLng? get origin => _origin;

  LatLng? get destination => _destination;

  String get originName => _originName;

  String get destinationName => _destinationName;

  // ==========================================
  // ROUTE VARIABLES
  // ==========================================

  List<DirectionsRoute> _routes = [];

  int _selectedRouteIndex = 0;

  List<DirectionsRoute> get routes => _routes;

  int get selectedRouteIndex => _selectedRouteIndex;

  DirectionsRoute? get selectedRoute {
    if (_routes.isEmpty) return null;

    return _routes[_selectedRouteIndex];
  }

  // ==========================================
  // LOADING VARIABLES
  // ==========================================

  bool _isLoading = false;

  bool get isLoading => _isLoading;

  String? _errorMessage;

  String? get errorMessage => _errorMessage;

  // ==========================================
  // ROUTE DISTANCE
  // ==========================================

  double get distanceInKm {
    return (selectedRoute?.distance ?? 0) / 1000;
  }

  // ==========================================
  // ROUTE DURATION
  // ==========================================

  double get durationInMinutes {
    return (selectedRoute?.duration ?? 0) / 60;
  }

  String get distanceText {
    return '${distanceInKm.toStringAsFixed(2)} km';
  }

  String get durationText {
    final minutes = durationInMinutes.round();

    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    if (hours > 0) {
      return '${hours}h ${remainingMinutes}m';
    }

    return '$minutes min';
  }

  // ==========================================
  // SEARCH PLACES
  // ==========================================

  Future<List<ELocation>> searchPlaces(
      String query,
      ) async {
    if (query.trim().length < 3) {
      return [];
    }

    return await _repository.searchPlaces(
      query: query,
      location: _origin,
    );
  }

  // ==========================================
  // SET ORIGIN
  // ==========================================

  void setOrigin(
      LatLng location,
      String name,
      ) {
    _origin = location;
    _originName = name;

    _clearRoutes();

    notifyListeners();
  }

  // ==========================================
  // SET DESTINATION
  // ==========================================

  void setDestination(
      LatLng location,
      String name,
      ) {
    _destination = location;
    _destinationName = name;

    _clearRoutes();

    notifyListeners();
  }

  // ==========================================
  // CURRENT GPS LOCATION
  // ==========================================

  Future<void> getCurrentLocation() async {

    try {

      _errorMessage = null;

      bool serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        throw Exception(
          'Please enable your location service',
        );
      }

      LocationPermission permission =
      await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {

        permission =
        await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {

        throw Exception(
          'Location permission not granted',
        );
      }

      final position =
      await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      _origin = LatLng(
        position.latitude,
        position.longitude,
      );

      String? fullAddress;
      try {
        final placemarks = await geo.Geocoding().placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final parts = <String>[];
          if (p.name != null && p.name!.trim().isNotEmpty && p.name != p.subLocality) {
            parts.add(p.name!.trim());
          }
          if (p.street != null && p.street!.trim().isNotEmpty) {
            parts.add(p.street!.trim());
          }
          if (p.subLocality != null && p.subLocality!.trim().isNotEmpty) {
            parts.add(p.subLocality!.trim());
          }
          if (p.locality != null && p.locality!.trim().isNotEmpty) {
            parts.add(p.locality!.trim());
          }
          if (p.administrativeArea != null && p.administrativeArea!.trim().isNotEmpty) {
            parts.add(p.administrativeArea!.trim());
          }
          if (p.postalCode != null && p.postalCode!.trim().isNotEmpty) {
            parts.add(p.postalCode!.trim());
          }
          if (parts.isNotEmpty) {
            fullAddress = parts.join(', ');
          }
        }
      } catch (_) {}

      if (fullAddress == null || fullAddress.isEmpty) {
        fullAddress = await _repository.getAddressFromCoordinates(_origin!);
      }

      _originName = fullAddress ??
          'Current Location (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)})';

      _clearRoutes();

      notifyListeners();

    } catch (e) {

      _errorMessage = e.toString();

      notifyListeners();

      rethrow;
    }
  }

  // ==========================================
  // FETCH ROUTES
  // ==========================================

  Future<void> fetchRoutes() async {

    if (_origin == null || _destination == null) {
      _errorMessage =
      'Please select origin and destination';

      notifyListeners();

      return;
    }

    _isLoading = true;

    _errorMessage = null;

    _routes = [];

    _selectedRouteIndex = 0;

    notifyListeners();

    try {

      final result = await _repository.getRoutes(
        origin: _origin!,
        destination: _destination!,
      );

      _routes = result;

      _selectedRouteIndex = 0;

    } catch (e) {

      _errorMessage = e.toString();

      _routes = [];

    } finally {

      _isLoading = false;

      notifyListeners();
    }
  }

  // ==========================================
  // SELECT ALTERNATIVE ROUTE
  // ==========================================

  void selectRoute(int index) {

    if (index < 0 || index >= _routes.length) {
      return;
    }

    _selectedRouteIndex = index;

    notifyListeners();
  }

  // ==========================================
  // CLEAR ROUTES
  // ==========================================

  void _clearRoutes() {

    _routes = [];

    _selectedRouteIndex = 0;
  }

  // ==========================================
  // CLEAR ALL DATA
  // ==========================================

  void clearNavigation() {

    _origin = null;
    _destination = null;

    _originName = 'Current Location';
    _destinationName = '';

    _clearRoutes();

    _errorMessage = null;

    notifyListeners();
  }
}
