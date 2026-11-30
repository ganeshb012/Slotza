import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/booking.dart';
import '../models/parking_listing.dart';
import '../services/api_service.dart';
import '../widgets/main_shell.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  int _tab = 0; // 0: Booked, 1: My Spaces, 2: Earnings & Requests
  bool _loading = true;
  String _error = '';

  List<BookingModel> _myBookings = [];
  List<ParkingListing> _myListings = [];
  List<BookingModel> _incomingBookings = [];
  OwnerEarningsSummary? _earnings;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final results = await Future.wait([
        ApiService.get('/api/bookings/my'),
        ApiService.get('/api/owners/listings'),
        ApiService.get('/api/owners/bookings'),
        ApiService.get('/api/owners/earnings'),
      ]);
      setState(() {
        _myBookings = (results[0] as List<dynamic>)
            .map((e) => BookingModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _myListings = (results[1] as List<dynamic>)
            .map((e) => ParkingListing.fromJson(e as Map<String, dynamic>))
            .toList();
        _incomingBookings = (results[2] as List<dynamic>)
            .map((e) => BookingModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _earnings = OwnerEarningsSummary.fromJson(results[3] as Map<String, dynamic>);
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancelBooking(int id) async {
    try {
      await ApiService.post('/api/bookings/$id/cancel');
      _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _toggleListing(ParkingListing item) async {
    await ApiService.put('/api/owners/listings/${item.id}', body: {'is_active': !item.isActive});
    _loadAll();
  }

  Future<void> _deleteListing(ParkingListing item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete parking space?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        content: Text(
          'Are you sure you want to delete "${item.title}"? This action cannot be undone.',
          style: const TextStyle(fontSize: 14, color: SlotzaTheme.slate600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: SlotzaTheme.roseRed, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService.delete('/api/owners/listings/${item.id}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${item.title}" deleted.')),
      );
      _loadAll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _hostAction(int id, String act) async {
    await ApiService.post('/api/owners/bookings/$id/action?action=$act');
    _loadAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildSlotzaAppBar(
        context,
        title: 'My Activity',
        subtitle: 'Booked & published parkings',
        showLogo: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                _pill(0, 'Booked (${_myBookings.length})'),
                const SizedBox(width: 8),
                _pill(1, 'My Spaces (${_myListings.length})'),
                const SizedBox(width: 8),
                _pill(2, 'Earnings'),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const LoadingView(message: 'Loading your activity...')
                : _error.isNotEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: ErrorView(message: _error, onRetry: _loadAll),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadAll,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                          children: [
                            if (_tab == 0) _buildBookedTab(),
                            if (_tab == 1) _buildMySpacesTab(),
                            if (_tab == 2) _buildEarningsTab(),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _pill(int idx, String label) {
    final active = _tab == idx;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tab = idx),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? SlotzaTheme.primaryGreen : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? SlotzaTheme.primaryGreen : SlotzaTheme.borderSlate),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : SlotzaTheme.slate900,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBookedTab() {
    if (_myBookings.isEmpty) {
      return const EmptyView(
        title: 'No bookings yet',
        subtitle: 'Find a nearby parking space on Home or Search and reserve your slot.',
      );
    }
    return Column(
      children: _myBookings
          .map(
            (b) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SlotzaTheme.borderSlate),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(b.listingTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                      ),
                      StatusBadge(status: b.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${b.bookingDate} • ${b.startTime} – ${b.endTime}', style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600)),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('₹${b.totalAmount} (Simulated)', style: const TextStyle(fontWeight: FontWeight.w900, color: SlotzaTheme.primaryGreen)),
                      Row(
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pushNamed(context, '/booking-confirmation', arguments: b.id),
                            child: const Text('Receipt'),
                          ),
                          if (b.status == 'pending' || b.status == 'confirmed')
                            TextButton(
                              onPressed: () => _cancelBooking(b.id),
                              child: const Text('Cancel', style: TextStyle(color: SlotzaTheme.roseRed)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildMySpacesTab() {
    if (_myListings.isEmpty) {
      return EmptyView(
        title: 'No published spaces yet',
        subtitle: 'Have an unused parking spot? Tap "+ Publish" at bottom-right so others can book it.',
        action: ElevatedButton.icon(
          onPressed: () async {
            await Navigator.pushNamed(context, '/owner/add');
            _loadAll();
          },
          icon: const Icon(Icons.add),
          label: const Text('Publish Unused Parking'),
        ),
      );
    }
    return Column(
      children: _myListings
          .map(
            (item) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SlotzaTheme.borderSlate),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                      StatusBadge(status: item.isActive ? 'active' : 'inactive'),
                    ],
                  ),
                  Text(item.address, style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '₹${item.hourlyRate.round()}/hr • ${item.totalSlots} slot(s)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, color: SlotzaTheme.primaryGreen),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () async {
                          await Navigator.pushNamed(context, '/owner/edit', arguments: item.id);
                          _loadAll();
                        },
                        child: const Text('Edit'),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => _toggleListing(item),
                        child: Text(item.isActive ? 'Pause' : 'Enable'),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => _deleteListing(item),
                        child: const Text('Delete', style: TextStyle(color: SlotzaTheme.roseRed)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildEarningsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF047857), SlotzaTheme.primaryGreen]),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your Net Earnings (88% Share)', style: TextStyle(color: Color(0xFFD1FAE5), fontSize: 12)),
              const SizedBox(height: 4),
              Text('₹${_earnings?.totalNetEarnings ?? 0}', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
              Text(
                'This week: ₹${_earnings?.thisWeekEarnings ?? 0} • Slotza fee: ${((_earnings?.commissionRate ?? 0.12) * 100).round()}%',
                style: const TextStyle(color: Color(0xFFD1FAE5), fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text('Incoming Bookings on Your Spaces', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        const SizedBox(height: 8),
        if (_incomingBookings.isEmpty)
          const EmptyView(title: 'No incoming bookings yet', subtitle: 'When someone books your published parking, it will appear here.')
        else
          ..._incomingBookings.map(
            (b) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SlotzaTheme.borderSlate),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(b.listingTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13))),
                      StatusBadge(status: b.status),
                    ],
                  ),
                  Text('Booked by ${b.customerName} • ${b.bookingDate} (${b.startTime}–${b.endTime})', style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600)),
                  const Divider(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('You earn: ₹${b.ownerEarnings}', style: const TextStyle(fontWeight: FontWeight.w900, color: SlotzaTheme.primaryGreen)),
                      if (b.status == 'pending' || b.status == 'confirmed')
                        Row(
                          children: [
                            TextButton(onPressed: () => _hostAction(b.id, 'complete'), child: const Text('Complete')),
                            TextButton(
                              onPressed: () => _hostAction(b.id, 'reject'),
                              child: const Text('Reject', style: TextStyle(color: SlotzaTheme.roseRed)),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
