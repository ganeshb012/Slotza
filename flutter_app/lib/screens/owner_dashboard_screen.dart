import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../models/booking.dart';
import '../models/parking_listing.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../widgets/main_shell.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class OwnerDashboardScreen extends StatefulWidget {
  final void Function(int tabIndex) onSwitchTab;
  const OwnerDashboardScreen({super.key, required this.onSwitchTab});

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  OwnerEarningsSummary? _earnings;
  List<ParkingListing> _listings = [];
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
      final results = await Future.wait([
        ApiService.get('/api/owners/earnings'),
        ApiService.get('/api/owners/listings'),
      ]);
      setState(() {
        _earnings = OwnerEarningsSummary.fromJson(results[0] as Map<String, dynamic>);
        _listings = (results[1] as List<dynamic>)
            .map((e) => ParkingListing.fromJson(e as Map<String, dynamic>))
            .toList();
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      appBar: buildSlotzaAppBar(context, title: 'Owner Studio', subtitle: 'Host: ${user?.name ?? "Partner"}'),
      body: _loading
          ? const LoadingView(message: 'Loading owner dashboard...')
          : _error.isNotEmpty
              ? Padding(padding: const EdgeInsets.all(16), child: ErrorView(message: _error, onRetry: _load))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF047857), Color(0xFF0D9488)]),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Total Net Earnings (88% Share)', style: TextStyle(color: Color(0xFFD1FAE5), fontSize: 12)),
                            const SizedBox(height: 4),
                            Text('₹${_earnings?.totalNetEarnings ?? 0}', style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
                            Text(
                              'This week: ₹${_earnings?.thisWeekEarnings ?? 0} • Fee: ${((_earnings?.commissionRate ?? 0.12) * 100).round()}%',
                              style: const TextStyle(color: Color(0xFFD1FAE5), fontSize: 11),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: SlotzaTheme.darkGreen),
                                    onPressed: () async {
                                      await Navigator.pushNamed(context, '/owner/add');
                                      _load();
                                    },
                                    icon: const Icon(Icons.add, size: 18),
                                    label: const Text('Add Space', style: TextStyle(fontSize: 12)),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.18)),
                                    onPressed: () => widget.onSwitchTab(4),
                                    icon: const Icon(Icons.mic, size: 18),
                                    label: const Text('Voice AI', style: TextStyle(fontSize: 12)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _statBox('Spaces', '${_listings.length}', () => widget.onSwitchTab(1)),
                          const SizedBox(width: 8),
                          _statBox(
                            'Active',
                            '${(_earnings?.confirmedBookingsCount ?? 0) + (_earnings?.pendingBookingsCount ?? 0)}',
                            () => widget.onSwitchTab(2),
                          ),
                          const SizedBox(width: 8),
                          _statBox('Completed', '${_earnings?.completedBookingsCount ?? 0}', () => widget.onSwitchTab(3)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text('Recent Bookings', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      ...(_earnings?.recentTransactions ?? []).take(4).map((b) => Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: SlotzaTheme.borderSlate),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(b.listingTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                      Text('${b.customerName} • ${b.bookingDate}', style: const TextStyle(fontSize: 11, color: SlotzaTheme.slate600)),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text('+₹${b.ownerEarnings}', style: const TextStyle(fontWeight: FontWeight.w900, color: SlotzaTheme.primaryGreen)),
                                    const SizedBox(height: 2),
                                    StatusBadge(status: b.status),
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

  Widget _statBox(String label, String val, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: SlotzaTheme.borderSlate),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(val, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              Text(label, style: const TextStyle(fontSize: 11, color: SlotzaTheme.slate600)),
            ],
          ),
        ),
      ),
    );
  }
}
