import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' hide Path;
import '../config/theme.dart';
import '../models/parking_listing.dart';
import '../services/api_service.dart';
import '../widgets/main_shell.dart';

class NearbyMapScreen extends StatefulWidget {
  const NearbyMapScreen({super.key});

  @override
  State<NearbyMapScreen> createState() => _NearbyMapScreenState();
}

class _NearbyMapScreenState extends State<NearbyMapScreen> {
  final _mapCtrl = MapController();
  final _queryCtrl = TextEditingController();
  LatLng _center = const LatLng(18.5362, 73.885);
  LatLng? _userLocation;
  List<ParkingListing> _listings = [];
  ParkingListing? _selected;
  String _gpsNote = '';
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _fetchSpots();
    _useGps();
  }

  Future<void> _fetchSpots([String? q]) async {
    try {
      final params = <String, String>{
        'lat': _center.latitude.toString(),
        'lng': _center.longitude.toString(),
      };
      if (q != null && q.trim().isNotEmpty) params['location'] = q.trim();
      final query = Uri(queryParameters: params).query;
      final raw = await ApiService.get('/api/parking/search?$query') as List<dynamic>;
      final list = raw.map((e) => ParkingListing.fromJson(e as Map<String, dynamic>)).toList();
      if (!mounted) return;
      setState(() {
        _listings = list;
      });
    } catch (_) {}
  }

  Future<void> _useGps() async {
    setState(() {
      _locating = true;
      _gpsNote = 'Fetching live GPS location...';
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) setState(() => _gpsNote = 'Location services disabled — enable GPS.');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) setState(() => _gpsNote = 'Location permission denied — use search above.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (!mounted) return;
      final live = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _center = live;
        _userLocation = live;
        _gpsNote = 'Centered on your live GPS location.';
      });
      _mapCtrl.move(live, 14.5);
      _fetchSpots(_queryCtrl.text);
    } catch (_) {
      if (mounted) setState(() => _gpsNote = 'GPS unavailable — showing default zone.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildSlotzaAppBar(
        context,
        title: 'Nearby Map',
        subtitle: 'OpenStreetMap • Free',
        showLogo: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _queryCtrl,
              onSubmitted: _fetchSpots,
              decoration: const InputDecoration(
                hintText: 'Search area fallback (Phoenix Mall...)',
                prefixIcon: Icon(Icons.search, size: 18),
              ),
            ),
          ),
          if (_gpsNote.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(_gpsNote, style: const TextStyle(fontSize: 11, color: SlotzaTheme.slate600)),
              ),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapCtrl,
                      options: MapOptions(
                        initialCenter: _center,
                        initialZoom: 13,
                        onTap: (_, __) {
                          if (_selected != null) setState(() => _selected = null);
                        },
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.slotza.app',
                        ),
                        if (_userLocation != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: _userLocation!,
                                width: 26,
                                height: 26,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2563EB).withValues(alpha: 0.22),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF2563EB),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 2.5),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        MarkerLayer(
                          markers: _listings.map((spot) {
                            return Marker(
                              point: LatLng(spot.latitude, spot.longitude),
                              width: 64,
                              height: 32,
                              child: GestureDetector(
                                onTap: () => setState(() {
                                  _selected = _selected?.id == spot.id ? null : spot;
                                }),
                                child: Container(
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _selected?.id == spot.id ? SlotzaTheme.slate900 : SlotzaTheme.primaryGreen,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: Colors.white, width: 2),
                                    boxShadow: SlotzaTheme.softShadow,
                                  ),
                                  child: Text(
                                    '₹${spot.hourlyRate.round()}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        if (_selected != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: LatLng(_selected!.latitude, _selected!.longitude),
                                width: 252,
                                height: 176,
                                alignment: Alignment.topCenter,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 22),
                                  child: _buildHoverCallout(_selected!),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    Positioned(
                      right: 14,
                      bottom: 14,
                      child: Material(
                        color: Colors.white,
                        elevation: 4,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _locating ? null : _useGps,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: _locating
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: SlotzaTheme.primaryGreen,
                                    ),
                                  )
                                : const Icon(
                                    Icons.my_location_rounded,
                                    size: 22,
                                    color: SlotzaTheme.primaryGreen,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHoverCallout(ParkingListing spot) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 248,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFA7F3D0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      spot.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: SlotzaTheme.slate900),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => setState(() => _selected = null),
                    child: const Icon(Icons.close_rounded, size: 16, color: SlotzaTheme.slate600),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                spot.address,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: SlotzaTheme.slate600),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: SlotzaTheme.lightGreenBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '₹${spot.hourlyRate.round()}/hr',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: SlotzaTheme.darkGreen),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: spot.isAvailableNow ? SlotzaTheme.lightGreenBg : const Color(0xFFFFE4E6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      spot.isAvailableNow ? '${spot.availableSlots ?? spot.totalSlots} Open' : 'Booked',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: spot.isAvailableNow ? SlotzaTheme.primaryGreen : SlotzaTheme.roseRed,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => Navigator.pushNamed(context, '/parking-details', arguments: spot.id),
                      child: const Text('Details', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () => Navigator.pushNamed(context, '/book', arguments: spot.id),
                      child: const Text('Book Slot', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        CustomPaint(
          size: const Size(14, 7),
          painter: _CalloutTrianglePainter(),
        ),
      ],
    );
  }
}

class _CalloutTrianglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
