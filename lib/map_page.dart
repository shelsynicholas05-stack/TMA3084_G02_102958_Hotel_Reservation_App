import 'package:material_ui/material_ui.dart';
import 'package:free_map/free_map.dart';
import 'package:geolocator/geolocator.dart';

import 'hotel.dart';
import 'hotel_service.dart';

class LocationAccessException implements Exception {
  final String message;

  final bool permissionDenied;

  const LocationAccessException(this.message) : permissionDenied = false;

  const LocationAccessException.denied({bool permanently = false})
      : permissionDenied = true,
        message = permanently
            ? 'Location access is blocked. You can still explore hotels manually. '
                'To enable location, check your browser or device settings.'
            : 'Location permission was denied. '
                'You can still explore hotels manually.';
}

class MapPage extends StatefulWidget {
  final Stream<List<Hotel>>? hotelStream;
  final Future<LatLng> Function()? locationProvider;
  final String? apiKey;
  final bool showMapTiles;

  const MapPage({
    super.key,
    this.hotelStream,
    this.locationProvider,
    this.apiKey,
    this.showMapTiles = true,
  });

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();

  static const String _defaultApiKey = String.fromEnvironment(
    'MAPTILER_API_KEY',
  );

  static const LatLng _initialLocation = LatLng(1.4650, 110.4260);

  late final String _apiKey;
  late final Stream<List<Hotel>> _hotelStream;

  bool _mapReady = false;
  bool _isLocating = false;

  LatLng? _userLocation;
  String? _permissionWarning;

  @override
  void initState() {
    super.initState();

    _apiKey = widget.apiKey ?? _defaultApiKey;

    _hotelStream =
        widget.hotelStream ??
        (_apiKey.isEmpty
            ? Stream<List<Hotel>>.value(const <Hotel>[])
            : HotelService().getHotels());
  }

  // Zoom in
  void _zoomIn() {
    if (!_mapReady) {
      return;
    }

    final camera = _mapController.camera;

    _mapController.move(
      camera.center,
      (camera.zoom + 1).clamp(3.0, 19.0).toDouble(),
    );
  }

  // Zoom out
  void _zoomOut() {
    if (!_mapReady) {
      return;
    }

    final camera = _mapController.camera;

    _mapController.move(
      camera.center,
      (camera.zoom - 1).clamp(3.0, 19.0).toDouble(),
    );
  }

  // Reset map
  void _resetMap() {
    if (!_mapReady) {
      return;
    }

    _mapController.move(_initialLocation, 15);
  }

  // Display location messages
  void _showLocationMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Retrieve actual device location
  Future<LatLng> _getDeviceLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw const LocationAccessException(
        'Location services are disabled. '
        'Please enable them.',
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw const LocationAccessException.denied();
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationAccessException.denied(permanently: true);
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );

    return LatLng(position.latitude, position.longitude);
  }

  // Locate Me
  Future<void> _locateMe() async {
    if (_isLocating || !_mapReady) {
      return;
    }

    setState(() {
      _isLocating = true;
    });

    try {
      final provider = widget.locationProvider ?? _getDeviceLocation;

      final location = await provider();

      if (!mounted) {
        return;
      }

      setState(() {
        _userLocation = location;
        _permissionWarning = null;
      });

      if (_mapReady) {
        _mapController.move(location, 15);
      }

      _showLocationMessage('Your location has been found.');
    } on LocationAccessException catch (error) {
      if (!mounted) return;
      if (error.permissionDenied) {
        setState(() {
          _permissionWarning = error.message;
        });
      } else {
        _showLocationMessage(error.message);
      }
    } catch (_) {
      _showLocationMessage(
        'Unable to obtain your location. '
        'Please check your location settings and try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }
  }

  // Validate hotel coordinates
  bool _hasValidCoordinates(Hotel hotel) {
    return hotel.latitude.isFinite &&
        hotel.longitude.isFinite &&
        hotel.latitude >= -90 &&
        hotel.latitude <= 90 &&
        hotel.longitude >= -180 &&
        hotel.longitude <= 180;
  }

  // Calculate straight-line distance in metres
  double _distanceToHotel(Hotel hotel) {
    final location = _userLocation;

    if (location == null) {
      return double.infinity;
    }

    return Geolocator.distanceBetween(
      location.latitude,
      location.longitude,
      hotel.latitude,
      hotel.longitude,
    );
  }

  // Find the nearest available hotel
  Hotel? _findNearestHotel(List<Hotel> hotels) {
    if (_userLocation == null) {
      return null;
    }

    Hotel? nearestHotel;
    double shortestDistance = double.infinity;

    for (final hotel in hotels) {
      if (!hotel.available || !_hasValidCoordinates(hotel)) {
        continue;
      }

      final distance = _distanceToHotel(hotel);

      if (distance < shortestDistance) {
        shortestDistance = distance;
        nearestHotel = hotel;
      }
    }

    return nearestHotel;
  }

  // Display hotel details
  void _showHotelDetails(Hotel hotel) {
    final distanceKm = _userLocation != null
        ? _distanceToHotel(hotel) / 1000
        : null;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 45,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Hotel name
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.hotel,
                        color: Colors.teal,
                        size: 32,
                      ),
                    ),

                    const SizedBox(width: 16),

                    Expanded(
                      child: Text(
                        hotel.name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Hotel address
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on_outlined, color: Colors.teal),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        hotel.address,
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Hotel rating
                Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber),

                    const SizedBox(width: 10),

                    Text(
                      '${hotel.rating.toStringAsFixed(1)} / 5',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),

                // Distance from user
                if (distanceKm != null) ...[
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      const Icon(Icons.near_me, color: Colors.blue),

                      const SizedBox(width: 10),

                      Expanded(
                        child: Text(
                          '${distanceKm.toStringAsFixed(2)} km away '
                          '(straight-line distance)',
                          style: const TextStyle(fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 20),

                const Text(
                  'About this hotel',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                Text(
                  hotel.description,
                  style: const TextStyle(fontSize: 15, height: 1.5),
                ),

                const SizedBox(height: 20),

                // Hotel price
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Price per night',
                        style: TextStyle(color: Colors.black87, fontSize: 14),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        'RM ${hotel.price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.teal,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            color: Colors.teal,
                            size: 18,
                          ),

                          SizedBox(width: 6),

                          Text(
                            'Available hotel',
                            style: TextStyle(
                              color: Colors.teal,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                    },
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Generate hotel markers
  List<Marker> _buildHotelMarkers(List<Hotel> hotels) {
    final nearestHotel = _findNearestHotel(hotels);

    return hotels
        .where((hotel) => hotel.available && _hasValidCoordinates(hotel))
        .map((hotel) {
          final isNearest = hotel.id == nearestHotel?.id;

          return Marker(
            point: LatLng(hotel.latitude, hotel.longitude),
            width: 48,
            height: 48,
            child: Tooltip(
              message: isNearest ? '${hotel.name} (Nearest hotel)' : hotel.name,
              child: GestureDetector(
                key: ValueKey('hotel-marker-${hotel.id}'),
                onTap: () {
                  _showHotelDetails(hotel);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isNearest
                        ? Colors.orange.shade700
                        : Colors.teal.shade700,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 5,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.hotel, color: Colors.white, size: 24),
                ),
              ),
            ),
          );
        })
        .toList();
  }

  // Generate user location marker
  List<Marker> _buildUserMarker() {
    final location = _userLocation;

    if (location == null) {
      return <Marker>[];
    }

    return [
      Marker(
        point: location,
        width: 40,
        height: 40,
        child: IgnorePointer(
          child: Container(
            key: const ValueKey('user-location-marker'),
            decoration: BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 5),
              ],
            ),
            child: const Icon(
              Icons.person_pin_circle,
              color: Colors.white,
              size: 25,
            ),
          ),
        ),
      ),
    ];
  }

  // Map header
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.teal.shade600, Colors.teal.shade300],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        children: [
          Icon(Icons.map_outlined, color: Colors.white, size: 36),

          SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Explore Nearby Hotels',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                SizedBox(height: 4),

                Text(
                  'UNIMAS, Kota Samarahan',
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Map control buttons
  Widget _buildMapControls() {
    return Positioned(
      top: 12,
      right: 12,
      child: Card(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: const ValueKey('zoom-in'),
              tooltip: 'Zoom in',
              onPressed: _zoomIn,
              icon: const Icon(Icons.add),
            ),

            const SizedBox(width: 32, child: Divider(height: 1)),

            IconButton(
              key: const ValueKey('zoom-out'),
              tooltip: 'Zoom out',
              onPressed: _zoomOut,
              icon: const Icon(Icons.remove),
            ),

            const SizedBox(width: 32, child: Divider(height: 1)),

            IconButton(
              key: const ValueKey('reset-map'),
              tooltip: 'Reset map',
              onPressed: _resetMap,
              icon: const Icon(Icons.center_focus_strong),
            ),

            const SizedBox(width: 32, child: Divider(height: 1)),

            IconButton(
              tooltip: 'Locate Me',
              onPressed: _isLocating ? null : _locateMe,
              icon: _isLocating
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location, color: Colors.teal),
            ),
          ],
        ),
      ),
    );
  }

  // Map attribution
  Widget _buildAttribution() {
    return Positioned(
      bottom: 0,
      right: 0,
      left: 0,
      child: Align(
        alignment: Alignment.bottomRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(8)),
          ),
          child: const Text(
            '© MapTiler © OpenStreetMap contributors',
            style: TextStyle(fontSize: 10, color: Colors.black87),
            textAlign: TextAlign.right,
          ),
        ),
      ),
    );
  }

  // Hotel count
  Widget _buildHotelCount(int count) {
    return Positioned(
      top: 12,
      left: 12,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.hotel, color: Colors.teal, size: 18),

              const SizedBox(width: 8),

              Text(
                '$count ${count == 1 ? 'hotel' : 'hotels'}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Map status messages
  Widget _buildStatusMessage(String message) {
    return Positioned(
      bottom: 35,
      left: 12,
      right: 12,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }

  // Nearest hotel information
  Widget _buildNearestHotelCard(Hotel hotel) {
    final distanceKm = _distanceToHotel(hotel) / 1000;

    return Card(
      key: const ValueKey('nearest-hotel-card'),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.near_me,
                color: Colors.orange.shade700,
                size: 28,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Nearest available hotel',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    hotel.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    '${distanceKm.toStringAsFixed(2)} km away',
                    style: const TextStyle(
                      color: Colors.teal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const Text(
                    'Straight-line distance',
                    style: TextStyle(fontSize: 11),
                  ),

                  const SizedBox(height: 4),

                  Text('RM ${hotel.price.toStringAsFixed(2)} / night'),
                ],
              ),
            ),

            IconButton(
              key: const ValueKey('view-nearest-hotel'),
              tooltip: 'View nearest hotel',
              onPressed: () {
                _showHotelDetails(hotel);
              },
              icon: const Icon(Icons.arrow_forward_ios, color: Colors.teal),
            ),
          ],
        ),
      ),
    );
  }

  // Full-width Locate Me button
  Widget _buildLocateButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          key: const ValueKey('locate-me-button'),
          onPressed: _isLocating ? null : _locateMe,
          icon: _isLocating
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.my_location),
          label: Text(_isLocating ? 'Finding your location...' : 'Locate Me'),
        ),
      ),
    );
  }

  // Interactive map
  Widget _buildMap(
    List<Hotel> hotels, {
    required bool isLoading,
    required bool hasError,
  }) {
    final markers = _buildHotelMarkers(hotels);

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _initialLocation,
                  initialZoom: 15,
                  minZoom: 3,
                  maxZoom: 19,
                  onMapReady: () {
                    _mapReady = true;
                  },
                ),
                children: [
                  // Map tiles are disabled during tests.
                  if (widget.showMapTiles)
                    TileLayer(
                      urlTemplate:
                          'https://api.maptiler.com/maps/'
                          'streets-v2/{z}/{x}/{y}.png'
                          '?key=$_apiKey',
                      userAgentPackageName: 'com.example.hotel_reservation_app',
                    ),

                  // Hotel and user markers
                  MarkerLayer(markers: [...markers, ..._buildUserMarker()]),
                ],
              ),

              _buildMapControls(),

              _buildAttribution(),

              if (!isLoading && !hasError) _buildHotelCount(markers.length),

              if (isLoading) _buildStatusMessage('Loading hotels...'),

              if (hasError)
                _buildStatusMessage(
                  'Unable to load hotels. '
                  'Please try again.',
                ),

              if (!isLoading && !hasError && markers.isEmpty)
                _buildStatusMessage('No available hotel locations found.'),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hotel Map'), centerTitle: true),

      body: _apiKey.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'MapTiler API key is not configured.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : SafeArea(
              child: StreamBuilder<List<Hotel>>(
                stream: _hotelStream,
                builder: (context, snapshot) {
                  final hotels = snapshot.hasError
                      ? const <Hotel>[]
                      : snapshot.data ?? const <Hotel>[];

                  final isLoading =
                      snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData;

                  final nearestHotel = _findNearestHotel(hotels);

                  return Column(
                    children: [
                      _buildHeader(),

                      if (_permissionWarning != null)
                        Semantics(
                          liveRegion: true,
                          child: Container(
                            width: double.infinity,
                            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.teal.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _permissionWarning!,
                              style: TextStyle(color: Colors.teal.shade900),
                            ),
                          ),
                        ),

                      _buildMap(
                        hotels,
                        isLoading: isLoading,
                        hasError: snapshot.hasError,
                      ),

                      if (nearestHotel != null && !snapshot.hasError)
                        _buildNearestHotelCard(nearestHotel),

                      _buildLocateButton(),
                    ],
                  );
                },
              ),
            ),
    );
  }
}
