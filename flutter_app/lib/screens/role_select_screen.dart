import 'package:flutter/material.dart';
import '../config/theme.dart';

class RoleSelectScreen extends StatelessWidget {
  const RoleSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose Your Role')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('How will you use Slotza?', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            const Text('Choose your primary role to personalize your experience.', style: TextStyle(color: SlotzaTheme.slate600, fontSize: 13)),
            const SizedBox(height: 24),
            _roleCard(
              context,
              icon: Icons.directions_car,
              title: 'I need Parking (Customer)',
              subtitle: 'Search nearby spots, compare hourly prices, and book via tap or voice AI.',
              onTap: () => Navigator.pushNamed(context, '/register', arguments: 'customer'),
            ),
            const SizedBox(height: 14),
            _roleCard(
              context,
              icon: Icons.apartment,
              title: 'I have Parking (Owner)',
              subtitle: 'List residential or commercial slots, accept bookings, and earn 88% per booking.',
              onTap: () => Navigator.pushNamed(context, '/register', arguments: 'owner'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roleCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: SlotzaTheme.borderSlate),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: SlotzaTheme.lightGreenBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: SlotzaTheme.primaryGreen, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: SlotzaTheme.slate400),
          ],
        ),
      ),
    );
  }
}
