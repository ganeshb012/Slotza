import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;

  static const _slides = [
    (
      icon: Icons.location_on,
      badge: 'Smart Discovery',
      title: 'Never circle the block for parking again',
      body: 'Discover unused residential apartment bays and commercial spots near malls, hospitals, and stations.',
    ),
    (
      icon: Icons.mic,
      badge: 'Voice + Text AI',
      title: 'Just ask Slotza AI in English, Hindi, or Marathi',
      body: 'Say "Find parking near Phoenix Mall for 3 hours under ₹100" and book verified spaces instantly.',
    ),
    (
      icon: Icons.currency_rupee,
      badge: 'Earn Passive Income',
      title: 'List your idle parking space in 60 seconds',
      body: 'Set hourly rates, choose available hours, manage bookings, and keep 88% of every booking.',
    ),
  ];

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('slotza_onboarded', true);
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_step];
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: SlotzaTheme.primaryGreen,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: const Text('S', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 8),
                      const Text('Slotza', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                    ],
                  ),
                  TextButton(onPressed: _finish, child: const Text('Skip', style: TextStyle(color: SlotzaTheme.slate600))),
                ],
              ),
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: SlotzaTheme.lightGreenBg,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFFD1FAE5)),
                ),
                child: Icon(slide.icon, size: 46, color: SlotzaTheme.primaryGreen),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  slide.badge,
                  style: const TextStyle(color: Color(0xFF065F46), fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                slide.title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, height: 1.2),
              ),
              const SizedBox(height: 12),
              Text(
                slide.body,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: SlotzaTheme.slate600, height: 1.5),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _slides.length,
                  (i) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 8,
                    width: i == _step ? 28 : 8,
                    decoration: BoxDecoration(
                      color: i == _step ? SlotzaTheme.primaryGreen : SlotzaTheme.borderSlate,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (_step < _slides.length - 1) {
                      setState(() => _step++);
                    } else {
                      _finish();
                    }
                  },
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: Text(_step < _slides.length - 1 ? 'Continue' : 'Get Started'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
