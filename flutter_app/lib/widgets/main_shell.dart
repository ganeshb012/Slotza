import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../services/auth_provider.dart';
import '../services/i18n.dart';
import '../screens/customer_home_screen.dart';
import '../screens/add_listing_screen.dart';
import '../screens/activity_screen.dart';
import '../screens/nearby_map_screen.dart';
import '../screens/profile_screen.dart';

class MainShell extends StatefulWidget {
  final int initialIndex;
  const MainShell({super.key, this.initialIndex = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<AuthProvider>().language;

    final pages = [
      CustomerHomeScreen(onSwitchTab: (i) => setState(() => _index = i == 4 ? 0 : i)),
      AddListingScreen(
        embedded: true,
        onPublished: () => setState(() => _index = 2),
      ),
      const ActivityScreen(),
      const NearbyMapScreen(),
      const ProfileScreen(embedded: true),
    ];

    final items = [
      BottomNavigationBarItem(
        icon: const Icon(Icons.search_rounded),
        label: SlotzaI18n.t(lang, 'search'),
      ),
      BottomNavigationBarItem(
        icon: const Icon(Icons.add_circle_outline_rounded),
        activeIcon: const Icon(Icons.add_circle_rounded),
        label: SlotzaI18n.t(lang, 'publish'),
      ),
      BottomNavigationBarItem(
        icon: const Icon(Icons.directions_car_outlined),
        activeIcon: const Icon(Icons.directions_car_rounded),
        label: SlotzaI18n.t(lang, 'yourSlots'),
      ),
      BottomNavigationBarItem(
        icon: const Icon(Icons.location_on_outlined),
        activeIcon: const Icon(Icons.location_on_rounded),
        label: SlotzaI18n.t(lang, 'map'),
      ),
      BottomNavigationBarItem(
        icon: const Icon(Icons.person_outline_rounded),
        activeIcon: const Icon(Icons.person_rounded),
        label: SlotzaI18n.t(lang, 'profile'),
      ),
    ];

    final safeIdx = _index.clamp(0, pages.length - 1);

    return Scaffold(
      body: pages[safeIdx],
      floatingActionButton: (safeIdx == 1 || safeIdx == 2)
          ? Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [SlotzaTheme.primaryGreen, SlotzaTheme.tealAccent],
                ),
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: SlotzaTheme.primaryGreen.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => Navigator.pushNamed(context, '/assistant'),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                        SizedBox(width: 7),
                        Text(
                          'Slotza AI',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : null,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: safeIdx,
          onTap: (i) => setState(() => _index = i),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: SlotzaTheme.primaryGreen,
          unselectedItemColor: SlotzaTheme.slate400,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11),
          elevation: 0,
          items: items,
        ),
      ),
    );
  }
}

AppBar buildSlotzaAppBar(
  BuildContext context, {
  required String title,
  String? subtitle,
  List<Widget>? actions,
  bool showBack = false,
  bool showLogo = true,
}) {
  return AppBar(
    automaticallyImplyLeading: showBack,
    titleSpacing: 16,
    title: Row(
      children: [
        if (showLogo) ...[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              boxShadow: SlotzaTheme.softShadow,
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset('assets/demo/slotza_logo.jpg', fit: BoxFit.cover),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: -0.3),
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: SlotzaTheme.slate600, fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ],
    ),
    actions: actions,
  );
}
