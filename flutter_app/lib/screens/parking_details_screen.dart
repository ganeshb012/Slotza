import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/parking_listing.dart';
import '../services/api_service.dart';
import '../widgets/parking_card.dart';
import '../widgets/state_views.dart';

class ParkingDetailsScreen extends StatefulWidget {
  const ParkingDetailsScreen({super.key});

  @override
  State<ParkingDetailsScreen> createState() => _ParkingDetailsScreenState();
}

class _ParkingDetailsScreenState extends State<ParkingDetailsScreen> {
  ParkingListing? _listing;
  bool _loading = true;
  String _error = '';
  int? _id;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id == null) {
      _id = ModalRoute.of(context)?.settings.arguments as int?;
      if (_id != null) _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final raw = await ApiService.get('/api/parking/$_id') as Map<String, dynamic>;
      setState(() => _listing = ParkingListing.fromJson(raw));
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Parking Details')),
      body: _loading
          ? const LoadingView(message: 'Loading details...')
          : _error.isNotEmpty
              ? Padding(padding: const EdgeInsets.all(16), child: ErrorView(message: _error, onRetry: _load))
              : _listing == null
                  ? const SizedBox.shrink()
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: ListingImage(imageUrl: _listing!.imageUrl, height: 190),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(_listing!.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                            ),
                            Text('₹${_listing!.hourlyRate.round()}/hr', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: SlotzaTheme.primaryGreen)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('${_listing!.address}, ${_listing!.city}', style: const TextStyle(fontSize: 13, color: SlotzaTheme.slate600)),
                        const SizedBox(height: 10),
                        Text(_listing!.description, style: const TextStyle(fontSize: 13, height: 1.5)),
                        if (_listing!.availabilitySlots.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: SlotzaTheme.lightGreenBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFA7F3D0)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.schedule_rounded, size: 16, color: SlotzaTheme.primaryGreen),
                                    SizedBox(width: 6),
                                    Text(
                                      'Available Date & Time',
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: SlotzaTheme.darkGreen),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ..._listing!.availabilitySlots.map((slot) {
                                  final dateLabel = (slot.availableDate != null && slot.availableDate!.isNotEmpty)
                                      ? slot.availableDate!
                                      : 'Every Day';
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      '$dateLabel • ${slot.startTime} – ${slot.endTime}',
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: SlotzaTheme.slate900),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _listing!.amenities
                              .map((a) => Chip(
                                    backgroundColor: SlotzaTheme.lightGreenBg,
                                    side: BorderSide.none,
                                    label: Text(a, style: const TextStyle(fontSize: 12, color: SlotzaTheme.darkGreen, fontWeight: FontWeight.w700)),
                                  ))
                              .toList(),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pushNamed(context, '/book', arguments: _listing!.id),
                            child: Text('Select Date & Book (₹${_listing!.hourlyRate.round()}/hr)'),
                          ),
                        ),
                      ],
                    ),
    );
  }
}
