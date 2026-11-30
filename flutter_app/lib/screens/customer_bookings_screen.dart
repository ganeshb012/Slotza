import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/booking.dart';
import '../services/api_service.dart';
import '../widgets/main_shell.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class CustomerBookingsScreen extends StatefulWidget {
  const CustomerBookingsScreen({super.key});

  @override
  State<CustomerBookingsScreen> createState() => _CustomerBookingsScreenState();
}

class _CustomerBookingsScreenState extends State<CustomerBookingsScreen> {
  List<BookingModel> _bookings = [];
  bool _showUpcoming = true;
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final raw = await ApiService.get('/api/bookings/my') as List<dynamic>;
      setState(() => _bookings = raw.map((e) => BookingModel.fromJson(e as Map<String, dynamic>)).toList());
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel(int id) async {
    try {
      await ApiService.post('/api/bookings/$id/cancel');
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _bookings.where((b) {
      final active = b.status == 'pending' || b.status == 'confirmed';
      return _showUpcoming ? active : !active;
    }).toList();

    return Scaffold(
      appBar: buildSlotzaAppBar(context, title: 'My Bookings', subtitle: 'Upcoming & past reservations'),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    selected: _showUpcoming,
                    label: const Text('Upcoming'),
                    onSelected: (_) => setState(() => _showUpcoming = true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    selected: !_showUpcoming,
                    label: const Text('Previous'),
                    onSelected: (_) => setState(() => _showUpcoming = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_loading)
              const LoadingView(message: 'Loading bookings...')
            else if (_error.isNotEmpty)
              ErrorView(message: _error, onRetry: _load)
            else if (list.isEmpty)
              const EmptyView(title: 'No bookings here', subtitle: 'Search nearby parking and reserve your slot.')
            else
              ...list.map((b) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: SlotzaTheme.borderSlate),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text(b.listingTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                            StatusBadge(status: b.status),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('${b.bookingDate} • ${b.startTime} – ${b.endTime}', style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600)),
                        const Divider(height: 18),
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
                                    onPressed: () => _cancel(b.id),
                                    child: const Text('Cancel', style: TextStyle(color: SlotzaTheme.roseRed)),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
