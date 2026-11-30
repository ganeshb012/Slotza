import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/parking_listing.dart';
import '../services/api_service.dart';
import '../widgets/main_shell.dart';
import '../widgets/parking_card.dart';
import '../widgets/state_views.dart';

class ParkingSearchScreen extends StatefulWidget {
  const ParkingSearchScreen({super.key});

  @override
  State<ParkingSearchScreen> createState() => _ParkingSearchScreenState();
}

class _ParkingSearchScreenState extends State<ParkingSearchScreen> {
  final _locationCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController();
  String _parkingType = 'all';
  String _sortBy = 'recommended';
  bool _onlyAvailable = true;
  bool _showFilters = false;
  bool _loading = true;
  String _error = '';
  List<ParkingListing> _results = [];

  @override
  void initState() {
    super.initState();
    _search();
  }

  Future<void> _search() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final params = <String, String>{
        'lat': '18.5204',
        'lng': '73.8567',
        'sort_by': _sortBy,
      };
      if (_locationCtrl.text.trim().isNotEmpty) params['location'] = _locationCtrl.text.trim();
      if (_budgetCtrl.text.trim().isNotEmpty) params['max_budget'] = _budgetCtrl.text.trim();
      if (_parkingType != 'all') params['parking_type'] = _parkingType;
      if (_onlyAvailable) params['only_available'] = 'true';

      final query = Uri(queryParameters: params).query;
      final raw = await ApiService.get('/api/parking/search?$query') as List<dynamic>;
      setState(() {
        _results = raw.map((e) => ParkingListing.fromJson(e as Map<String, dynamic>)).toList();
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildSlotzaAppBar(context, title: 'Search Parking', subtitle: 'Live availability & filters'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _locationCtrl,
                  onSubmitted: (_) => _search(),
                  decoration: const InputDecoration(
                    hintText: 'Location (Phoenix Mall, Hospital, Station...)',
                    prefixIcon: Icon(Icons.search, size: 18),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: _showFilters ? SlotzaTheme.primaryGreen : Colors.white,
                  foregroundColor: _showFilters ? Colors.white : SlotzaTheme.slate900,
                ),
                onPressed: () => setState(() => _showFilters = !_showFilters),
                icon: const Icon(Icons.tune),
              ),
            ],
          ),
          if (_showFilters) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SlotzaTheme.borderSlate),
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _budgetCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Max Budget (₹)', hintText: 'e.g. 100'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _parkingType,
                          decoration: const InputDecoration(labelText: 'Type'),
                          items: const [
                            DropdownMenuItem(value: 'all', child: Text('All')),
                            DropdownMenuItem(value: 'covered', child: Text('Covered')),
                            DropdownMenuItem(value: 'apartment', child: Text('Apartment')),
                            DropdownMenuItem(value: 'open', child: Text('Open')),
                            DropdownMenuItem(value: 'commercial', child: Text('Commercial')),
                          ],
                          onChanged: (v) => setState(() => _parkingType = v ?? 'all'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _sortBy,
                          decoration: const InputDecoration(labelText: 'Sort'),
                          items: const [
                            DropdownMenuItem(value: 'recommended', child: Text('Recommended')),
                            DropdownMenuItem(value: 'price_asc', child: Text('Price: Low')),
                            DropdownMenuItem(value: 'distance', child: Text('Nearest')),
                          ],
                          onChanged: (v) => setState(() => _sortBy = v ?? 'recommended'),
                        ),
                      ),
                    ],
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _onlyAvailable,
                    activeColor: SlotzaTheme.primaryGreen,
                    onChanged: (v) => setState(() => _onlyAvailable = v ?? true),
                    title: const Text('Only available spaces', style: TextStyle(fontSize: 13)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          ElevatedButton(onPressed: _search, child: const Text('Apply Search & Filters')),
          const SizedBox(height: 14),
          if (_loading)
            const LoadingView(message: 'Searching live database...')
          else if (_error.isNotEmpty)
            ErrorView(message: _error, onRetry: _search)
          else if (_results.isEmpty)
            const EmptyView(title: 'No matching parking found', subtitle: 'Try clearing filters or another landmark.')
          else
            ..._results.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: ParkingCard(
                  listing: item,
                  onViewDetails: () => Navigator.pushNamed(context, '/parking-details', arguments: item.id),
                  onBook: () => Navigator.pushNamed(context, '/book', arguments: item.id),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
