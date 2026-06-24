import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../../../providers/connectivity_provider.dart';
import '../../../../providers/location_provider.dart';
import '../../../../services/cache_service.dart';
import 'package:flutkit/helpers/theme/app_theme.dart';

class LocationMapScreen extends StatefulWidget {
  const LocationMapScreen({super.key});

  @override
  State<LocationMapScreen> createState() => _LocationMapScreenState();
}

class _LocationMapScreenState extends State<LocationMapScreen> {
  GoogleMapController? _mapController;
  MapType _mapType = MapType.normal;
  Set<Marker> _markers = {};
  Set<Circle> _circles = {};
  bool _showAccuracyCircle = true;

  static const LatLng _defaultLocation = LatLng(41.0082, 28.9784); // Istanbul

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initLocation();
    });
  }

  Future<void> _initLocation() async {
    final locationProvider = context.read<LocationProvider>();

    // Try to load cached location first for offline support
    final cached = CacheService.get<Map>('last_location');
    if (cached != null) {
      _updateMapWithLocation(
        lat: (cached['lat'] as num).toDouble(),
        lng: (cached['lng'] as num).toDouble(),
        accuracy: (cached['accuracy'] as num?)?.toDouble(),
      );
    }

    // Fetch fresh location
    await locationProvider.getCurrentLocation();
    if (locationProvider.hasLocation) {
      final loc = locationProvider.currentLocation!;
      _updateMapWithLocation(
        lat: loc.latitude,
        lng: loc.longitude,
        accuracy: loc.accuracy,
      );

      // Cache the location for offline use
      await CacheService.save(
        'last_location',
        {'lat': loc.latitude, 'lng': loc.longitude, 'accuracy': loc.accuracy},
        ttl: const Duration(hours: 1),
      );
    }
  }

  void _updateMapWithLocation({
    required double lat,
    required double lng,
    double? accuracy,
  }) {
    final latLng = LatLng(lat, lng);
    final theme = AppTheme.employeeCommunication;
    final colorScheme = theme.colorScheme;

    setState(() {
      _markers = {
        Marker(
          markerId: const MarkerId('current_location'),
          position: latLng,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: InfoWindow(
            title: 'Konumunuz',
            snippet: accuracy != null ? '±${accuracy.toStringAsFixed(0)}m hassasiyet' : null,
          ),
        ),
      };

      if (_showAccuracyCircle && accuracy != null) {
        _circles = {
          Circle(
            circleId: const CircleId('accuracy_circle'),
            center: latLng,
            radius: accuracy,
            fillColor: colorScheme.primary.withOpacity(0.1),
            strokeColor: colorScheme.primary.withOpacity(0.4),
            strokeWidth: 1,
          ),
        };
      }
    });

    _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: latLng, zoom: 16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.employeeCommunication;
    final colorScheme = theme.colorScheme;

    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: const Text('Konum & Harita'),
          actions: [
            PopupMenuButton<MapType>(
              icon: const Icon(Icons.layers_outlined),
              tooltip: 'Harita Tipi',
              onSelected: (type) => setState(() => _mapType = type),
              itemBuilder: (_) => [
                const PopupMenuItem(value: MapType.normal, child: Text('Normal')),
                const PopupMenuItem(value: MapType.satellite, child: Text('Uydu')),
                const PopupMenuItem(value: MapType.terrain, child: Text('Arazi')),
                const PopupMenuItem(value: MapType.hybrid, child: Text('Hibrit')),
              ],
            ),
          ],
        ),
        body: Stack(
          children: [
            // Map
            GoogleMap(
              onMapCreated: (controller) {
                _mapController = controller;
              },
              initialCameraPosition: const CameraPosition(
                target: _defaultLocation,
                zoom: 12,
              ),
              mapType: _mapType,
              markers: _markers,
              circles: _circles,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              compassEnabled: true,
              mapToolbarEnabled: false,
            ),

            // Info Panel (bottom)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildInfoPanel(theme, colorScheme),
            ),

            // Controls (right)
            Positioned(
              right: 16,
              bottom: 280,
              child: _buildMapControls(theme, colorScheme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoPanel(ThemeData theme, ColorScheme colorScheme) {
    return Consumer2<LocationProvider, ConnectivityProvider>(
      builder: (context, location, connectivity, _) {
        return Container(
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurface.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status row
                    Row(
                      children: [
                        _buildStatusBadge(location, connectivity, theme, colorScheme),
                        const Spacer(),
                        if (!connectivity.isOnline)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.customTheme.colorWarning.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.cloud_off, size: 12, color: AppTheme.customTheme.colorWarning),
                                const SizedBox(width: 4),
                                Text('Çevrimdışı', style: TextStyle(fontSize: 11, color: AppTheme.customTheme.colorWarning, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Location details
                    if (location.hasLocation) ...[
                      _buildLocationDetails(location, theme, colorScheme),
                    ] else if (location.status == LocationStatus.loading) ...[
                      _buildLoadingState(colorScheme),
                    ] else if (location.status == LocationStatus.denied || location.status == LocationStatus.error) ...[
                      _buildErrorState(location, colorScheme),
                    ] else ...[
                      _buildIdleState(colorScheme),
                    ],
                    const SizedBox(height: 16),
                    // Get Location Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: location.status == LocationStatus.loading ? null : _initLocation,
                        icon: location.status == LocationStatus.loading
                            ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(colorScheme.onPrimary)))
                            : const Icon(Icons.my_location, size: 18),
                        label: Text(location.status == LocationStatus.loading ? 'Konum Alınıyor...' : 'Konumu Güncelle'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(LocationProvider location, ConnectivityProvider connectivity, ThemeData theme, ColorScheme colorScheme) {
    Color color;
    String text;
    IconData icon;

    switch (location.status) {
      case LocationStatus.success:
        color = AppTheme.customTheme.colorSuccess;
        text = 'Konum Alındı';
        icon = Icons.check_circle;
        break;
      case LocationStatus.loading:
        color = AppTheme.customTheme.colorWarning;
        text = 'Alınıyor...';
        icon = Icons.location_searching;
        break;
      case LocationStatus.denied:
        color = colorScheme.error;
        text = 'İzin Reddedildi';
        icon = Icons.location_disabled;
        break;
      case LocationStatus.error:
        color = colorScheme.error;
        text = 'Hata';
        icon = Icons.error_outline;
        break;
      default:
        color = colorScheme.onSurfaceVariant;
        text = 'Hazır';
        icon = Icons.location_on_outlined;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(text, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildLocationDetails(LocationProvider location, ThemeData theme, ColorScheme colorScheme) {
    final loc = location.currentLocation!;
    return Column(
      children: [
        _buildDetailRow(
          icon: Icons.pin_drop,
          label: 'Koordinatlar',
          value: loc.formattedCoordinates,
          color: colorScheme.primary,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildDetailCard(
                icon: Icons.my_location,
                label: 'Hassasiyet',
                value: loc.accuracyText,
                color: AppTheme.customTheme.colorSuccess,
              ),
            ),
            const SizedBox(width: 10),
            if (loc.altitude != null)
              Expanded(
                child: _buildDetailCard(
                  icon: Icons.terrain,
                  label: 'Yükseklik',
                  value: '${loc.altitude!.toStringAsFixed(0)}m',
                  color: AppTheme.customTheme.colorWarning,
                ),
              ),
            if (loc.speed != null && loc.speed! > 0.5)
              Expanded(
                child: _buildDetailCard(
                  icon: Icons.speed,
                  label: 'Hız',
                  value: '${(loc.speed! * 3.6).toStringAsFixed(1)} km/h',
                  color: const Color(0xFF8B5CF6),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Builder(builder: (context) => Text(label, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant))),
              Builder(builder: (context) => Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.onSurface))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 6),
          Builder(builder: (context) => Text(label, style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant))),
          Builder(builder: (context) => Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.onSurface))),
        ],
      ),
    );
  }

  Widget _buildLoadingState(ColorScheme colorScheme) {
    return Row(
      children: [
        SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary))),
        const SizedBox(width: 12),
        Text('GPS konumu alınıyor...', style: TextStyle(color: colorScheme.onSurfaceVariant)),
      ],
    );
  }

  Widget _buildErrorState(LocationProvider location, ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.warning_amber, color: colorScheme.error, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                location.errorMessage ?? 'Konum alınamadı',
                style: TextStyle(color: colorScheme.error, fontSize: 13),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () => location.openAppSettings(),
          icon: const Icon(Icons.settings, size: 16),
          label: const Text('Ayarları Aç'),
          style: TextButton.styleFrom(foregroundColor: colorScheme.primary, padding: EdgeInsets.zero),
        ),
      ],
    );
  }

  Widget _buildIdleState(ColorScheme colorScheme) {
    return Text(
      'GPS konumunuzu almak için butona tıklayın.',
      style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 14),
    );
  }

  Widget _buildMapControls(ThemeData theme, ColorScheme colorScheme) {
    return Column(
      children: [
        _buildControlFAB(theme, colorScheme,
          icon: Icons.add,
          onTap: () => _mapController?.animateCamera(CameraUpdate.zoomIn()),
        ),
        const SizedBox(height: 8),
        _buildControlFAB(theme, colorScheme,
          icon: Icons.remove,
          onTap: () => _mapController?.animateCamera(CameraUpdate.zoomOut()),
        ),
        const SizedBox(height: 8),
        _buildControlFAB(theme, colorScheme,
          icon: _showAccuracyCircle ? Icons.radio_button_checked : Icons.radio_button_unchecked,
          onTap: () {
            setState(() {
              _showAccuracyCircle = !_showAccuracyCircle;
              if (!_showAccuracyCircle) _circles.clear();
            });
            if (_showAccuracyCircle) _initLocation();
          },
          tooltip: 'Hassasiyet Dairesi',
        ),
      ],
    );
  }

  Widget _buildControlFAB(ThemeData theme, ColorScheme colorScheme, {required IconData icon, required VoidCallback onTap, String? tooltip}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: Icon(icon, size: 22, color: colorScheme.onSurfaceVariant),
      ),
    );
  }
}
