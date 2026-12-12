
import 'package:mappls_gl/mappls_gl.dart';

class MapplsRepository {

  // ==========================================
  // SEARCH LOCATION
  // ==========================================

  Future<List<ELocation>> searchPlaces({
    required String query,
    LatLng? location,
  }) async {
    try {
      if (query.trim().isEmpty) {
        return [];
      }

      final response = await MapplsTextSearch(
        query: query.trim(),
        location: location,
      ).callTextSearch();

      return response?.suggestedLocations ?? [];

    } catch (e) {
      throw Exception('Location search failed: $e');
    }
  }

  // ==========================================
  // REVERSE GEOCODE (GET ADDRESS)
  // ==========================================

  Future<String?> getAddressFromCoordinates(LatLng location) async {
    try {
      print('Fetching address for location: ${location.latitude}, ${location.longitude}');

      // 2. Fallback to Reverse Geocode
      final response = await MapplsReverseGeocode(
        location: location,
      ).callReverseGeocode();

      if (response != null) {
        print('ReverseGeocode responseCode: ${response.responseCode}, results length: ${response.results?.length}');
        if (response.results != null && response.results!.isNotEmpty) {
          final place = response.results!.first;
          print('ReverseGeocode place json: ${place.toJson()}');

          final parts = <String>[];

          // i. Point of Interest (poi) or House Name / House Number
          if (place.poi != null && place.poi!.trim().isNotEmpty) {
            parts.add(place.poi!.trim());
          } else {
            if (place.houseName != null && place.houseName!.trim().isNotEmpty) {
              parts.add(place.houseName!.trim());
            }
            if (place.houseNumber != null && place.houseNumber!.trim().isNotEmpty) {
              parts.add(place.houseNumber!.trim());
            }
          }

          // ii. Street name
          if (place.street != null && place.street!.trim().isNotEmpty) {
            parts.add(place.street!.trim());
          }

          // iii. Sub-locality / Locality
          if (place.subSubLocality != null && place.subSubLocality!.trim().isNotEmpty) {
            parts.add(place.subSubLocality!.trim());
          }
          if (place.subLocality != null && place.subLocality!.trim().isNotEmpty) {
            parts.add(place.subLocality!.trim());
          }
          if (place.locality != null && place.locality!.trim().isNotEmpty) {
            parts.add(place.locality!.trim());
          }

          // iv. Area / City / State / Pincode
          if (place.area != null && place.area!.trim().isNotEmpty) {
            parts.add(place.area!.trim());
          }
          if (place.city != null && place.city!.trim().isNotEmpty) {
            parts.add(place.city!.trim());
          }
          if (place.state != null && place.state!.trim().isNotEmpty) {
            parts.add(place.state!.trim().isNotEmpty ? place.state!.trim() : '');
          }
          if (place.pincode != null && place.pincode!.trim().isNotEmpty) {
            parts.add(place.pincode!.trim());
          }

          if (parts.isNotEmpty) {
            final constructed = parts.join(', ');
            print('Constructed address from parts: $constructed');
            return constructed;
          }

          final fallback = place.formattedAddress ??
              place.area ??
              place.locality;
          print('Fallback address: $fallback');
          return fallback;
        }
      }
      return null;
    } catch (e) {
      print('getAddressFromCoordinates error: $e');
      return null;
    }
  }

  // ==========================================
  // GET DIRECTIONS
  // ==========================================

  Future<List<DirectionsRoute>> getRoutes({
    required LatLng origin,
    required LatLng destination,
  }) async {
    try {

      final response = await MapplsDirection(
        origin: origin,
        destination: destination,

        profile: DirectionCriteria.PROFILE_DRIVING,

        alternatives: true,

        steps: true,

        overview: DirectionCriteria.OVERVIEW_FULL,

        geometries: DirectionCriteria.GEOMETRY_POLYLINE6,

      ).callDirection();

      if (response == null) {
        throw Exception('No response received');
      }

      if (response.routes == null ||
          response.routes!.isEmpty) {
        throw Exception('No route found');
      }

      return response.routes!;

    } catch (e) {
      throw Exception('Unable to fetch directions: $e');
    }
  }
}
