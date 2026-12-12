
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
