import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../models/parking_listing.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../services/i18n.dart';
import '../widgets/main_shell.dart';
import '../widgets/parking_card.dart';
import '../widgets/state_views.dart';

class CustomerHomeScreen extends StatefulWidget {
  final void Function(int tabIndex) onSwitchTab;
  const CustomerHomeScreen({super.key, required this.onSwitchTab});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  final _searchCtrl = TextEditingController();
  List<ParkingListing> _allListings = [];
  List<ParkingListing> _listings = [];
  bool _loading = true;
  String _error = '';
  Timer? _debounce;

  static const _quickSpots = ['Phoenix Mall', 'Hospital', 'Railway Station', 'Koregaon Park'];

  @override
  void initState() {
    super.initState();
    _loadNearby();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadNearby({String query = ''}) async {
    setState(() {
      if (_allListings.isEmpty) _loading = true;
      _error = '';
    });
    try {
      final q = query.trim();
      final endpoint = q.isEmpty
          ? '/api/parking/search?lat=18.5204&lng=73.8567'
          : '/api/parking/search?lat=18.5204&lng=73.8567&query=${Uri.encodeQueryComponent(q)}';
      final raw = await ApiService.get(endpoint) as List<dynamic>;
      final fetched = raw.map((e) => ParkingListing.fromJson(e as Map<String, dynamic>)).toList();
      if (!mounted) return;
      setState(() {
        if (q.isEmpty) _allListings = fetched;
        _listings = fetched;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onSearchChanged(String value) {
    final q = value.trim().toLowerCase();
    // Instant local filter on every keystroke
    if (_allListings.isNotEmpty) {
      setState(() {
        _listings = q.isEmpty
            ? _allListings
            : _allListings.where((item) {
                return item.title.toLowerCase().contains(q) ||
                    item.address.toLowerCase().contains(q) ||
                    item.landmark.toLowerCase().contains(q) ||
                    item.city.toLowerCase().contains(q) ||
                    item.parkingType.toLowerCase().contains(q);
              }).toList();
      });
    }
    // Sync with backend search after brief debounce
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      _loadNearby(query: value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final lang = auth.language;
    final firstName = (auth.user?.name ?? 'Driver').split(' ').first;

    return Scaffold(
      appBar: buildSlotzaAppBar(context, title: 'Slotza', subtitle: SlotzaI18n.t(lang, 'appTagline')),
      body: RefreshIndicator(
        onRefresh: _loadNearby,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [SlotzaTheme.darkGreen, SlotzaTheme.primaryGreen, SlotzaTheme.tealAccent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: SlotzaTheme.primaryGreen.withValues(alpha: 0.25),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${SlotzaI18n.t(lang, "hello")}, $firstName 👋',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${SlotzaI18n.t(lang, "findParking")} ${SlotzaI18n.t(lang, "nearYourDestination")}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: _onSearchChanged,
                          onSubmitted: (v) => _loadNearby(query: v),
                          decoration: InputDecoration(
                            fillColor: Colors.white,
                            hintText: SlotzaI18n.t(lang, 'searchPlaceholder'),
                            prefixIcon: const Icon(Icons.search_rounded, size: 20, color: SlotzaTheme.primaryGreen),
                            suffixIcon: _searchCtrl.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close_rounded, size: 18, color: SlotzaTheme.slate600),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      _onSearchChanged('');
                                    },
                                  )
                                : null,
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => Navigator.pushNamed(context, '/search'),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(Icons.tune_rounded, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _quickSpots.map((spot) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            onTap: () {
                              _searchCtrl.text = spot;
                              _onSearchChanged(spot);
                            },
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.location_on_rounded, size: 13, color: Colors.white),
                                  const SizedBox(width: 4),
                                  Text(
                                    spot,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () => Navigator.pushNamed(context, '/assistant'),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: SlotzaTheme.softShadow,
                  border: Border.all(color: const Color(0xFFD1FAE5)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [SlotzaTheme.primaryGreen, SlotzaTheme.tealAccent],
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(Icons.mic_rounded, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            SlotzaI18n.t(lang, 'askAiTitle'),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: SlotzaTheme.slate900),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            SlotzaI18n.t(lang, 'askAiSample'),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: SlotzaTheme.slate600),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: SlotzaTheme.primaryGreen),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  SlotzaI18n.t(lang, 'nearbySpaces'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: -0.3),
                ),
                TextButton.icon(
                  onPressed: () => widget.onSwitchTab(3),
                  icon: const Icon(Icons.map_outlined, size: 16),
                  label: const Text('Open Map', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            if (_loading)
              const LoadingView(message: 'Finding nearby parking...')
            else if (_error.isNotEmpty)
              ErrorView(message: _error, onRetry: _loadNearby)
            else if (_listings.isEmpty)
              const EmptyView(
                title: 'No parking spaces yet',
                subtitle: 'Tap the Publish tab below to list your unused parking space!',
              )
            else
              ..._listings.map(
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
      ),
    );
  }
}
