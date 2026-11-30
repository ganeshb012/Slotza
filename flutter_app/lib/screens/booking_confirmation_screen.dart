import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/booking.dart';
import '../services/api_service.dart';
import '../widgets/state_views.dart';

class BookingConfirmationScreen extends StatefulWidget {
  const BookingConfirmationScreen({super.key});

  @override
  State<BookingConfirmationScreen> createState() => _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  BookingModel? _booking;
  bool _loading = true;
  String _error = '';
  int? _bookingId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bookingId == null) {
      _bookingId = ModalRoute.of(context)?.settings.arguments as int?;
      if (_bookingId != null) _load();
    }
  }

  Future<void> _load() async {
    try {
      final raw = await ApiService.get('/api/bookings/$_bookingId') as Map<String, dynamic>;
      setState(() => _booking = BookingModel.fromJson(raw));
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Booking Confirmed')),
      body: _loading
          ? const LoadingView(message: 'Loading receipt...')
          : _error.isNotEmpty
              ? Padding(padding: const EdgeInsets.all(16), child: ErrorView(message: _error, onRetry: _load))
              : _booking == null
                  ? const SizedBox.shrink()
                  : ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        const Center(
                          child: CircleAvatar(
                            radius: 34,
                            backgroundColor: Color(0xFFD1FAE5),
                            child: Icon(Icons.check_circle, color: SlotzaTheme.primaryGreen, size: 42),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Center(child: Text('Parking Reserved!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900))),
                        Center(child: Text('Booking #${_booking!.id} • ${_booking!.status}', style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600))),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: SlotzaTheme.borderSlate),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_booking!.listingTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                              Text(_booking!.listingAddress, style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600)),
                              const Divider(height: 20),
                              Text('Date: ${_booking!.bookingDate} (${_booking!.startTime} – ${_booking!.endTime})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 6),
                              if (_booking!.payment != null) ...[
                                Text(_booking!.payment!.simulationNotice, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: SlotzaTheme.amberGold)),
                                const SizedBox(height: 6),
                                Text('Ref: ${_booking!.payment!.transactionRef}', style: const TextStyle(fontSize: 12)),
                              ],
                              const SizedBox(height: 8),
                              Text('Total Paid (Simulated): ₹${_booking!.totalAmount}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: SlotzaTheme.primaryGreen)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pushNamedAndRemoveUntil(context, '/main', (_) => false),
                            child: const Text('Back to Home'),
                          ),
                        ),
                      ],
                    ),
    );
  }
}
