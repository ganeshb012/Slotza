import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/booking.dart';
import '../services/api_service.dart';
import '../widgets/main_shell.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class OwnerEarningsScreen extends StatefulWidget {
  const OwnerEarningsScreen({super.key});

  @override
  State<OwnerEarningsScreen> createState() => _OwnerEarningsScreenState();
}

class _OwnerEarningsScreenState extends State<OwnerEarningsScreen> {
  OwnerEarningsSummary? _summary;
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
      final raw = await ApiService.get('/api/owners/earnings') as Map<String, dynamic>;
      setState(() => _summary = OwnerEarningsSummary.fromJson(raw));
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildSlotzaAppBar(context, title: 'Earnings & Payouts', subtitle: 'Transparent 88% / 12% split'),
      body: _loading
          ? const LoadingView(message: 'Calculating earnings...')
          : _error.isNotEmpty
              ? Padding(padding: const EdgeInsets.all(16), child: ErrorView(message: _error, onRetry: _load))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF047857), SlotzaTheme.primaryGreen]),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total Net Owner Earnings', style: TextStyle(color: Color(0xFFD1FAE5), fontSize: 12)),
                          Text('₹${_summary?.totalNetEarnings ?? 0}', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('This Week: ₹${_summary?.thisWeekEarnings ?? 0}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                              Text('This Month: ₹${_summary?.thisMonthEarnings ?? 0}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                            ],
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
                        children: [
                          _row('Gross Revenue', '₹${_summary?.totalGrossRevenue ?? 0}'),
                          _row('Slotza Fee (${((_summary?.commissionRate ?? 0.12) * 100).round()}%)', '-₹${_summary?.totalPlatformCommission ?? 0}'),
                          const Divider(height: 18),
                          _row('Net Payout to You', '₹${_summary?.totalNetEarnings ?? 0}', bold: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Transactions', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    ...(_summary?.recentTransactions ?? []).map((tx) => ListTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          tileColor: Colors.white,
                          title: Text(tx.listingTitle, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          subtitle: Text('${tx.bookingDate} • ${tx.durationHours}h', style: const TextStyle(fontSize: 11)),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('+₹${tx.ownerEarnings}', style: const TextStyle(fontWeight: FontWeight.w900, color: SlotzaTheme.primaryGreen)),
                              StatusBadge(status: tx.status),
                            ],
                          ),
                        )),
                  ],
                ),
    );
  }

  Widget _row(String k, String v, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: TextStyle(fontSize: bold ? 14 : 12, fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
          Text(v, style: TextStyle(fontSize: bold ? 16 : 12, fontWeight: FontWeight.w800, color: bold ? SlotzaTheme.primaryGreen : null)),
        ],
      ),
    );
  }
}
