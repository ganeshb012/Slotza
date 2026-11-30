import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/booking.dart';
import '../services/api_service.dart';
import '../widgets/main_shell.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class OwnerBookingsScreen extends StatefulWidget {
  const OwnerBookingsScreen({super.key});

  @override
  State<OwnerBookingsScreen> createState() => _OwnerBookingsScreenState();
}

class _OwnerBookingsScreenState extends State<OwnerBookingsScreen> {
  List<BookingModel> _bookings = [];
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
      final raw = await ApiService.get('/api/owners/bookings') as List<dynamic>;
      setState(() => _bookings = raw.map((e) => BookingModel.fromJson(e as Map<String, dynamic>)).toList());
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _action(int id, String act) async {
    await ApiService.post('/api/owners/bookings/$id/action?action=$act');
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildSlotzaAppBar(context, title: 'Incoming Bookings', subtitle: 'Approve, complete, or manage'),
      body: _loading
          ? const LoadingView(message: 'Loading owner bookings...')
          : _error.isNotEmpty
              ? Padding(padding: const EdgeInsets.all(16), child: ErrorView(message: _error, onRetry: _load))
              : _bookings.isEmpty
                  ? const Padding(padding: EdgeInsets.all(16), child: EmptyView(title: 'No bookings yet'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _bookings.length,
                      itemBuilder: (_, idx) {
                        final b = _bookings[idx];
                        return Container(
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
                                  Expanded(child: Text(b.listingTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                                  StatusBadge(status: b.status),
                                ],
                              ),
                              Text('Driver: ${b.customerName} • ${b.bookingDate} (${b.startTime}–${b.endTime})', style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600)),
                              const Divider(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Net: ₹${b.ownerEarnings}', style: const TextStyle(fontWeight: FontWeight.w900, color: SlotzaTheme.primaryGreen)),
                                  Row(
                                    children: [
                                      if (b.status == 'pending')
                                        TextButton(onPressed: () => _action(b.id, 'accept'), child: const Text('Accept')),
                                      if (b.status == 'pending' || b.status == 'confirmed') ...[
                                        TextButton(onPressed: () => _action(b.id, 'complete'), child: const Text('Complete')),
                                        TextButton(onPressed: () => _action(b.id, 'reject'), child: const Text('Reject', style: TextStyle(color: SlotzaTheme.roseRed))),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}
