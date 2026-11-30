import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/parking_listing.dart';
import '../services/api_service.dart';
import '../widgets/main_shell.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';

class OwnerListingsScreen extends StatefulWidget {
  const OwnerListingsScreen({super.key});

  @override
  State<OwnerListingsScreen> createState() => _OwnerListingsScreenState();
}

class _OwnerListingsScreenState extends State<OwnerListingsScreen> {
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
      final raw = await ApiService.get('/api/owners/listings') as List<dynamic>;
      setState(() => _listings = raw.map((e) => ParkingListing.fromJson(e as Map<String, dynamic>)).toList());
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleActive(ParkingListing item) async {
    await ApiService.put('/api/owners/listings/${item.id}', body: {'is_active': !item.isActive});
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildSlotzaAppBar(
        context,
        title: 'My Parking Spaces',
        subtitle: 'Manage rates & availability',
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle, color: SlotzaTheme.primaryGreen),
            onPressed: () async {
              await Navigator.pushNamed(context, '/owner/add');
              _load();
            },
          ),
        ],
      ),
      body: _loading
          ? const LoadingView(message: 'Loading your listings...')
          : _error.isNotEmpty
              ? Padding(padding: const EdgeInsets.all(16), child: ErrorView(message: _error, onRetry: _load))
              : _listings.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: EmptyView(
                        title: 'No parking listings yet',
                        subtitle: 'List your residential or commercial space to start earning.',
                        action: ElevatedButton(
                          onPressed: () async {
                            await Navigator.pushNamed(context, '/owner/add');
                            _load();
                          },
                          child: const Text('Add First Listing'),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _listings.length,
                      itemBuilder: (_, idx) {
                        final item = _listings[idx];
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
                                  Expanded(child: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                                  StatusBadge(status: item.isActive ? 'active' : 'inactive'),
                                ],
                              ),
                              Text(item.address, style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600)),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('₹${item.hourlyRate.round()}/hr • ${item.totalSlots} slot(s)', style: const TextStyle(fontWeight: FontWeight.w800, color: SlotzaTheme.primaryGreen)),
                                  Row(
                                    children: [
                                      TextButton(
                                        onPressed: () async {
                                          await Navigator.pushNamed(context, '/owner/edit', arguments: item.id);
                                          _load();
                                        },
                                        child: const Text('Edit'),
                                      ),
                                      TextButton(
                                        onPressed: () => _toggleActive(item),
                                        child: Text(item.isActive ? 'Pause' : 'Enable'),
                                      ),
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
