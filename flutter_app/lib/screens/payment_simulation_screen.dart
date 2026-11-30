import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/booking.dart';
import '../services/api_service.dart';
import 'booking_details_screen.dart';

class PaymentSimulationScreen extends StatefulWidget {
  const PaymentSimulationScreen({super.key});

  @override
  State<PaymentSimulationScreen> createState() => _PaymentSimulationScreenState();
}

class _PaymentSimulationScreenState extends State<PaymentSimulationScreen> {
  String _method = 'upi_sim';
  bool _submitting = false;
  String _error = '';

  Future<void> _confirm(Map<String, dynamic> args) async {
    setState(() {
      _submitting = true;
      _error = '';
    });
    try {
      final res = await ApiService.post('/api/bookings', body: {
        'listing_id': args['listing_id'],
        'booking_date': args['booking_date'],
        'start_time': args['start_time'],
        'end_time': args['end_time'],
        'vehicle_number': args['vehicle_number'],
        'notes': args['notes'],
        'payment_method': _method,
      }) as Map<String, dynamic>;
      if (args['listing_id'] is int) {
        BookingDetailsScreen.clearSavedSelection(args['listing_id'] as int);
      }
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/booking-confirmation', arguments: res['id']);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final preview = args?['preview'] as CostPreview?;

    if (args == null || preview == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Simulated Payment')),
        body: const Center(child: Text('No booking selected.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Payment Simulation')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: SlotzaTheme.amberGold),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'SIMULATED PROTOTYPE PAYMENT — No real money charged.',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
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
                Text(preview.listingTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 4),
                Text('${args["booking_date"]} • ${args["start_time"]} – ${args["end_time"]}', style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600)),
                const Divider(height: 20),
                const Text(
                  'Fare Summary',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: SlotzaTheme.slate900),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Base Parking Fare (${preview.durationHours} hrs)',
                      style: const TextStyle(fontSize: 13, color: SlotzaTheme.slate600),
                    ),
                    Text('₹${preview.baseAmount}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Convenience & Processing Fee',
                      style: TextStyle(fontSize: 13, color: SlotzaTheme.slate600),
                    ),
                    Text(
                      '₹${preview.processingFee.toStringAsFixed(preview.processingFee % 1 == 0 ? 0 : 2)}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const Divider(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Net Payable Amount', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    Text('₹${preview.totalAmount}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: SlotzaTheme.primaryGreen)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          RadioListTile<String>(
            value: 'upi_sim',
            groupValue: _method,
            onChanged: (v) => setState(() => _method = v!),
            title: const Text('UPI (Simulated)'),
            subtitle: const Text('GPay / PhonePe test flow'),
          ),
          RadioListTile<String>(
            value: 'card_sim',
            groupValue: _method,
            onChanged: (v) => setState(() => _method = v!),
            title: const Text('Card (Simulated)'),
            subtitle: const Text('Visa / Mastercard demo mode'),
          ),
          RadioListTile<String>(
            value: 'wallet_sim',
            groupValue: _method,
            onChanged: (v) => setState(() => _method = v!),
            title: const Text('Slotza Wallet (Simulated)'),
          ),
          if (_error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(_error, style: const TextStyle(color: SlotzaTheme.roseRed, fontSize: 12)),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submitting ? null : () => _confirm(args),
              child: Text(_submitting ? 'Confirming...' : 'Complete Simulated Pay ₹${preview.totalAmount}'),
            ),
          ),
        ],
      ),
    );
  }
}
