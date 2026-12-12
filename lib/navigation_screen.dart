
import 'package:flutter/material.dart';
import 'package:mappls_gl/mappls_gl.dart';
import 'package:provider/provider.dart';

import 'location_search_field.dart';
import 'navigation_provider.dart';


class NavigationScreen extends StatefulWidget {

  const NavigationScreen({super.key});

  @override
  State<NavigationScreen> createState() =>
      _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {

  MapplsMapController? _mapController;

  bool _styleLoaded = false;

  bool _syncScheduled = false;

  bool _isRendering = false;

  NavigationProvider? _provider;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final provider = context.read<NavigationProvider>();

    if (_provider != provider) {

      _provider?.removeListener(_onProviderChanged);

      _provider = provider;

      _provider!.addListener(_onProviderChanged);
    }
  }

  @override
  void dispose() {

    _provider?.removeListener(_onProviderChanged);

    super.dispose();
  }

  // ==========================================
  // MAP CREATED
  // ==========================================

  void _onMapCreated(MapplsMapController controller) {

    _mapController = controller;
  }

  // ==========================================
  // MAP STYLE LOADED
  // ==========================================

  void _onStyleLoaded() {

    _styleLoaded = true;

    _scheduleMapSync();
  }

  // ==========================================
  // PROVIDER LISTENER
  // ==========================================

  void _onProviderChanged() {

    _scheduleMapSync();
  }

  void _scheduleMapSync() {

    if (!_styleLoaded ||
        _mapController == null ||
        _syncScheduled) {
      return;
    }

    _syncScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {

      _syncScheduled = false;

      if (!mounted) return;

      await _renderMap();
    });
  }

  // ==========================================
  // RENDER MAP ANNOTATIONS
  // ==========================================

  Future<void> _renderMap() async {

    if (_isRendering ||
        !_styleLoaded ||
        _mapController == null) {
      return;
    }

    _isRendering = true;

    try {

      final provider = _provider!;

      final controller = _mapController!;

      // Remove previous annotations.

      await controller.clearLines();

      await controller.clearCircles();

      // Draw selected route.

      final route = provider.selectedRoute;

      List<LatLng> routePoints = [];

      if (route?.geometry != null) {

        routePoints = _decodePolyline6(
          route!.geometry!,
        );

        if (routePoints.isNotEmpty) {

          await controller.addLine(
            LineOptions(
              geometry: routePoints,
              lineColor: '#1565C0',
              lineWidth: 6,
              lineOpacity: 0.9,
            ),
          );
        }
      }

      // Origin marker.

      if (provider.origin != null) {

        await controller.addCircle(
          CircleOptions(
            geometry: provider.origin!,
            circleRadius: 10,
            circleColor: '#16A34A',
            circleStrokeColor: '#FFFFFF',
            circleStrokeWidth: 3,
          ),
        );
      }

      // Destination marker.

      if (provider.destination != null) {

        await controller.addCircle(
          CircleOptions(
            geometry: provider.destination!,
            circleRadius: 10,
            circleColor: '#DC2626',
            circleStrokeColor: '#FFFFFF',
            circleStrokeWidth: 3,
          ),
        );
      }

      // Move camera to show the route.

      if (routePoints.isNotEmpty) {

        final minLat = routePoints
            .map((point) => point.latitude)
            .reduce((a, b) => a < b ? a : b);

        final maxLat = routePoints
            .map((point) => point.latitude)
            .reduce((a, b) => a > b ? a : b);

        final minLng = routePoints
            .map((point) => point.longitude)
            .reduce((a, b) => a < b ? a : b);

        final maxLng = routePoints
            .map((point) => point.longitude)
            .reduce((a, b) => a > b ? a : b);

        final center = LatLng(
          (minLat + maxLat) / 2,
          (minLng + maxLng) / 2,
        );

        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(
            center,
            11.5,
          ),
          duration: const Duration(milliseconds: 800),
        );

      } else if (provider.origin != null) {

        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(
            provider.origin!,
            13,
          ),
        );
      }

    } catch (e) {

      debugPrint('Map rendering error: $e');

    } finally {

      _isRendering = false;
    }
  }

  // ==========================================
  // POLYLINE 6 DECODER
  // ==========================================

  List<LatLng> _decodePolyline6(String encoded) {

    final List<LatLng> points = [];

    int index = 0;

    int latitude = 0;

    int longitude = 0;

    while (index < encoded.length) {

      int result = 0;

      int shift = 0;

      int byte;

      do {

        if (index >= encoded.length) {
          throw FormatException('Invalid polyline');
        }

        byte = encoded.codeUnitAt(index++) - 63;

        result |= (byte & 0x1F) << shift;

        shift += 5;

      } while (byte >= 0x20);

      final deltaLatitude = (result & 1) != 0
          ? ~(result >> 1)
          : (result >> 1);

      latitude += deltaLatitude;

      result = 0;

      shift = 0;

      do {

        if (index >= encoded.length) {
          throw FormatException('Invalid polyline');
        }

        byte = encoded.codeUnitAt(index++) - 63;

        result |= (byte & 0x1F) << shift;

        shift += 5;

      } while (byte >= 0x20);

      final deltaLongitude = (result & 1) != 0
          ? ~(result >> 1)
          : (result >> 1);

      longitude += deltaLongitude;

      points.add(
        LatLng(
          latitude / 1000000,
          longitude / 1000000,
        ),
      );
    }

    return points;
  }

  // ==========================================
  // SELECT ORIGIN
  // ==========================================

  Future<void> _selectOrigin(ELocation place) async {

    final provider = context.read<NavigationProvider>();

    provider.setOrigin(
      LatLng(
        place.latitude!,
        place.longitude!,
      ),
      place.placeName ?? 'Selected Origin',
    );

    if (provider.destination != null) {
      await provider.fetchRoutes();
    }
  }

  // ==========================================
  // SELECT DESTINATION
  // ==========================================

  Future<void> _selectDestination(ELocation place) async {

    final provider = context.read<NavigationProvider>();

    provider.setDestination(
      LatLng(
        place.latitude!,
        place.longitude!,
      ),
      place.placeName ?? 'Selected Destination',
    );

    if (provider.origin != null) {
      await provider.fetchRoutes();
    }
  }

  // ==========================================
  // GET CURRENT LOCATION
  // ==========================================

  Future<void> _useCurrentLocation() async {

    final provider = context.read<NavigationProvider>();

    try {

      await provider.getCurrentLocation();

      if (provider.destination != null) {
        await provider.fetchRoutes();
      }

    } catch (e) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  // ==========================================
  // FIND ROUTE BUTTON
  // ==========================================

  Future<void> _findRoute() async {

    final provider = context.read<NavigationProvider>();

    if (provider.origin == null ||
        provider.destination == null) {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select origin and destination',
          ),
        ),
      );

      return;
    }

    await provider.fetchRoutes();
  }

  // ==========================================
  // MAIN UI
  // ==========================================

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        title: const Text('Mappls Navigation'),
        centerTitle: true,
      ),

      body: Consumer<NavigationProvider>(

        builder: (context, provider, child) {

          return Stack(

            children: [

              // =================================
              // MAP
              // =================================

              MapplsMap(

                initialCameraPosition: const CameraPosition(
                  target: LatLng(12.9716, 77.5946),
                  zoom: 11.5,
                ),

                myLocationEnabled: false,

                myLocationTrackingMode:
                MyLocationTrackingMode.none,

                onMapCreated: _onMapCreated,

                onStyleLoadedCallback: _onStyleLoaded,

              ),

              // =================================
              // SEARCH PANEL
              // =================================

              Positioned(
                top: 12,
                left: 12,
                right: 12,

                child: Card(
                  elevation: 5,

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),

                  child: Padding(
                    padding: const EdgeInsets.all(12),

                    child: Column(
                      mainAxisSize: MainAxisSize.min,

                      children: [

                        LocationSearchField(

                          key: ValueKey(
                            'origin-${provider.originName}-${provider.origin}',
                          ),

                          provider: provider,

                          initialValue: provider.originName,

                          hintText: 'Choose starting location',

                          prefixIcon: Icons.my_location,

                          onPlaceSelected: _selectOrigin,

                          onTap: _useCurrentLocation,
                        ),

                        const SizedBox(height: 10),

                        LocationSearchField(

                          provider: provider,

                          key: ValueKey(
                            'destination-${provider.destinationName}',
                          ),

                          initialValue: provider.destinationName,

                          hintText: 'Search destination',

                          prefixIcon: Icons.location_on,

                          onPlaceSelected: _selectDestination,
                        ),

                        const SizedBox(height: 12),

                        SizedBox(
                          width: double.infinity,

                          child: ElevatedButton.icon(

                            onPressed: provider.isLoading
                                ? null
                                : _findRoute,

                            icon: const Icon(
                              Icons.directions,
                            ),

                            label: const Text(
                              'Find Route',
                            ),

                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                vertical: 13,
                              ),
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),

                      ],
                    ),
                  ),
                ),
              ),

              // =================================
              // CURRENT LOCATION BUTTON
              // =================================

              Positioned(
                right: 16,
                bottom: provider.routes.isNotEmpty
                    ? 190
                    : 25,

                child: FloatingActionButton(
                  heroTag: 'current_location',

                  backgroundColor: Colors.white,

                  foregroundColor: Colors.blue,

                  onPressed: _useCurrentLocation,

                  child: const Icon(
                    Icons.my_location,
                  ),
                ),
              ),

              // =================================
              // ROUTE LOADING
              // =================================

              if (provider.isLoading)

                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,

                  child: LinearProgressIndicator(),
                ),

              // =================================
              // ERROR MESSAGE
              // =================================

              if (provider.errorMessage != null)

                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 15,

                  child: Card(
                    color: Colors.red.shade50,

                    child: Padding(
                      padding: const EdgeInsets.all(12),

                      child: Text(
                        provider.errorMessage!,
                        style: const TextStyle(
                          color: Colors.red,
                        ),
                      ),
                    ),
                  ),
                ),

              // =================================
              // ROUTE INFORMATION
              // =================================

              if (provider.routes.isNotEmpty)

                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,

                  child: _buildRouteInformation(provider),
                ),

            ],
          );
        },
      ),
    );
  }

  // ==========================================
  // ROUTE INFORMATION CARD
  // ==========================================

  Widget _buildRouteInformation(
      NavigationProvider provider,
      ) {

    return Container(

      padding: const EdgeInsets.all(16),

      decoration: const BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),

        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
          ),
        ],
      ),

      child: Column(
        mainAxisSize: MainAxisSize.min,

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          const Text(
            'Available Routes',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          Row(
            children: [

              const Icon(
                Icons.route,
                color: Colors.blue,
              ),

              const SizedBox(width: 10),

              Text(
                provider.distanceText,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),

              const SizedBox(width: 20),

              const Icon(
                Icons.access_time,
                color: Colors.green,
              ),

              const SizedBox(width: 8),

              Text(
                provider.durationText,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          SizedBox(
            height: 72,

            child: ListView.builder(

              scrollDirection: Axis.horizontal,

              itemCount: provider.routes.length,

              itemBuilder: (context, index) {

                final isSelected =
                    provider.selectedRouteIndex == index;

                final route = provider.routes[index];

                final distance =
                ((route.distance ?? 0) / 1000)
                    .toStringAsFixed(2);

                final duration =
                ((route.duration ?? 0) / 60)
                    .round();

                return GestureDetector(

                  onTap: () {
                    provider.selectRoute(index);
                  },

                  child: Container(

                    width: 145,

                    margin: const EdgeInsets.only(
                      right: 10,
                    ),

                    padding: const EdgeInsets.all(10),

                    decoration: BoxDecoration(

                      color: isSelected
                          ? Colors.blue.shade50
                          : Colors.grey.shade100,

                      borderRadius: BorderRadius.circular(12),

                      border: Border.all(
                        color: isSelected
                            ? Colors.blue
                            : Colors.transparent,
                        width: 1.5,
                      ),
                    ),

                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      mainAxisAlignment: MainAxisAlignment.center,

                      children: [

                        Text(
                          'Route ${index + 1}',

                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? Colors.blue
                                : Colors.black,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          '$distance km • $duration min',

                          style: const TextStyle(
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
