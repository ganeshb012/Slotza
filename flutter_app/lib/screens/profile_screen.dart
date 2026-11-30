import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../models/user.dart';
import '../services/auth_provider.dart';
import '../services/i18n.dart';
import 'owner_earnings_screen.dart';

class ProfileScreen extends StatefulWidget {
  final bool embedded;
  const ProfileScreen({super.key, this.embedded = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _openEditProfileSheet(SlotzaUser? user, {String? focusTitle}) async {
    final nameCtrl = TextEditingController(text: user?.name ?? '');
    final phoneCtrl = TextEditingController(text: user?.phone ?? '');
    final emailCtrl = TextEditingController(text: user?.email ?? '');
    final vehicleCtrl = TextEditingController(text: user?.vehicleNumber ?? '');
    bool saving = false;
    String? errorText;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> save() async {
              setSheetState(() {
                saving = true;
                errorText = null;
              });
              try {
                await context.read<AuthProvider>().updateProfile({
                  'name': nameCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                  if (emailCtrl.text.trim().isNotEmpty) 'email': emailCtrl.text.trim(),
                  'vehicle_number': vehicleCtrl.text.trim().toUpperCase(),
                });
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Profile details updated.')),
                );
              } catch (e) {
                if (!ctx.mounted) return;
                setSheetState(() {
                  errorText = e.toString().replaceFirst('Exception: ', '');
                });
              } finally {
                if (ctx.mounted) setSheetState(() => saving = false);
              }
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: SlotzaTheme.borderSlate,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      focusTitle ?? 'Edit personal details',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: SlotzaTheme.slate900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Keep your parking profile accurate for smooth check-ins.',
                      style: TextStyle(fontSize: 13, color: SlotzaTheme.slate600),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: vehicleCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Vehicle Number (e.g. MH12AB1234)',
                        prefixIcon: Icon(Icons.directions_car_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (errorText != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.error_outline_rounded, size: 18, color: SlotzaTheme.roseRed),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                errorText!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: SlotzaTheme.roseRed,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: saving ? null : save,
                        child: saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Save changes'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showInfoSheet(String title, String body, {IconData icon = Icons.info_outline_rounded}) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: SlotzaTheme.borderSlate,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: SlotzaTheme.lightGreenBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: SlotzaTheme.primaryGreen, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: SlotzaTheme.slate900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              body,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: SlotzaTheme.slate600,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Got it'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(AuthProvider auth) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out of Slotza?'),
        content: const Text('You can sign back in anytime using your phone number or email.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: SlotzaTheme.roseRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    await auth.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final lang = auth.language;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: widget.embedded
            ? null
            : AppBar(
                title: Text(SlotzaI18n.t(lang, 'profile')),
              ),
        body: SafeArea(
          top: widget.embedded,
          child: Column(
            children: [
              Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    bottom: BorderSide(color: SlotzaTheme.borderSlate, width: 1),
                  ),
                ),
                child: TabBar(
                  labelColor: SlotzaTheme.slate900,
                  unselectedLabelColor: SlotzaTheme.slate600,
                  labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  unselectedLabelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  indicatorColor: SlotzaTheme.primaryGreen,
                  indicatorWeight: 3,
                  indicatorSize: TabBarIndicatorSize.tab,
                  tabs: [
                    Tab(text: SlotzaI18n.t(lang, 'aboutYou')),
                    Tab(text: SlotzaI18n.t(lang, 'accountTab')),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildAboutYouTab(user),
                    _buildAccountTab(auth, user),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAboutYouTab(SlotzaUser? user) {
    final name = (user?.name.trim().isNotEmpty ?? false) ? user!.name.trim() : 'Slotza Member';
    final hasName = user?.name.trim().isNotEmpty ?? false;
    final hasPhone = user?.phone?.trim().isNotEmpty ?? false;
    final hasEmail = user?.email?.trim().isNotEmpty ?? false;
    final hasVehicle = user?.vehicleNumber?.trim().isNotEmpty ?? false;

    final completedSteps = [hasName, hasPhone, hasEmail, hasVehicle].where((v) => v).length;

    String nextStepPrompt;
    if (!hasVehicle) {
      nextStepPrompt = 'Add your vehicle number';
    } else if (!hasEmail) {
      nextStepPrompt = 'Add your email address';
    } else if (!hasPhone) {
      nextStepPrompt = 'Add your phone number';
    } else {
      nextStepPrompt = 'Profile complete • Edit details';
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 108),
      children: [
        // Large BlaBlaCar-style Profile Header
        InkWell(
          onTap: () => _openEditProfileSheet(user),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [SlotzaTheme.primaryGreen, SlotzaTheme.tealAccent],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: SlotzaTheme.softShadow,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    name[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: SlotzaTheme.slate900,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        completedSteps >= 3 ? 'Verified Parker & Host' : 'Active Member',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: SlotzaTheme.slate600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 26,
                  color: SlotzaTheme.slate600,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),

        // Complete your profile card (BlaBlaCar-style soft card with segmented progress bar)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: SlotzaTheme.lightGreenBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFD1FAE5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Complete your profile',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: SlotzaTheme.slate900,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'This helps build trust, encouraging hosts and drivers to book or share parking with you.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: SlotzaTheme.slate600,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '$completedSteps out of 4 complete',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: SlotzaTheme.slate900,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: List.generate(4, (index) {
                  final filled = index < completedSteps;
                  return Expanded(
                    child: Container(
                      height: 6,
                      margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                      decoration: BoxDecoration(
                        color: filled ? SlotzaTheme.primaryGreen : const Color(0xFFD1FAE5),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => _openEditProfileSheet(user, focusTitle: nextStepPrompt),
                child: Text(
                  nextStepPrompt,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: SlotzaTheme.primaryGreen,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Edit personal details link
        InkWell(
          onTap: () => _openEditProfileSheet(user),
          borderRadius: BorderRadius.circular(10),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Edit personal details',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: SlotzaTheme.primaryGreen,
              ),
            ),
          ),
        ),

        const Divider(height: 32, color: SlotzaTheme.borderSlate),

        // Verify your profile (NO Govt ID)
        const Text(
          'Verify your profile',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: SlotzaTheme.slate900,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 14),
        _buildVerifyRow(
          verified: hasEmail,
          title: hasEmail ? user!.email! : 'Confirm your email',
          subtitle: hasEmail ? 'Verified email address' : 'Add email for booking receipts & alerts',
          onTap: () => _openEditProfileSheet(user, focusTitle: 'Confirm Email'),
        ),
        const SizedBox(height: 14),
        _buildVerifyRow(
          verified: hasPhone,
          title: hasPhone ? user!.phone! : 'Add your phone number',
          subtitle: hasPhone ? 'Verified mobile number' : 'Required for quick gate entry & OTPs',
          onTap: () => _openEditProfileSheet(user, focusTitle: 'Phone Number'),
        ),
        const SizedBox(height: 14),
        _buildVerifyRow(
          verified: hasVehicle,
          title: hasVehicle ? user!.vehicleNumber! : 'Add your vehicle number',
          subtitle: hasVehicle
              ? 'Verified vehicle number'
              : 'Helps hosts identify your car or bike at entry',
          onTap: () => _openEditProfileSheet(user, focusTitle: 'Add Vehicle Number'),
        ),

        const Divider(height: 36, color: SlotzaTheme.borderSlate),

        // Your parking reliability (domain-aligned replacement for carpooling reliability)
        const Text(
          'Your parking reliability',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: SlotzaTheme.slate900,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 14),
        _buildReliabilityRow(
          icon: Icons.verified_user_outlined,
          title: 'Active Slotza Parker & Host',
          subtitle: 'One unified account to book nearby slots or publish your own.',
        ),
        const SizedBox(height: 14),
        _buildReliabilityRow(
          icon: Icons.schedule_rounded,
          title: 'On-time check-ins',
          subtitle: 'Consistent arrival & smooth exits build higher host trust.',
        ),
      ],
    );
  }

  Widget _buildVerifyRow({
    required bool verified,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(
              verified ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
              color: SlotzaTheme.primaryGreen,
              size: 24,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: verified ? FontWeight.w600 : FontWeight.w700,
                      color: verified ? SlotzaTheme.slate900 : SlotzaTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: SlotzaTheme.slate600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReliabilityRow({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: SlotzaTheme.slateBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: SlotzaTheme.darkGreen),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: SlotzaTheme.slate900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  color: SlotzaTheme.slate600,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAccountTab(AuthProvider auth, SlotzaUser? user) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 108),
      children: [
        _accountTile(
          'My vehicles',
          subtitle: user?.vehicleNumber?.isNotEmpty == true
              ? user!.vehicleNumber
              : 'Add your car or two-wheeler plate',
          onTap: () => _openEditProfileSheet(user, focusTitle: 'My Vehicles'),
        ),
        const Divider(height: 1, color: SlotzaTheme.borderSlate),
        _accountTile(
          'Find parking near me',
          onTap: () => Navigator.pushNamed(context, '/search'),
        ),
        const Divider(height: 1, color: SlotzaTheme.borderSlate),
        _accountTile(
          'Help & Support',
          onTap: () => _showInfoSheet(
            'Slotza Help & Support',
            'Need help with a booking, gate access, or hosting your parking space?\n\nYou can ask Slotza AI anytime from the bottom-right button, or reach us at support@slotza.in.',
            icon: Icons.help_outline_rounded,
          ),
        ),

        const SizedBox(height: 14),
        const Divider(height: 1, color: SlotzaTheme.borderSlate),

        _accountTile(
          'Communication preferences',
          onTap: () => Navigator.pushNamed(context, '/settings'),
        ),
        const Divider(height: 1, color: SlotzaTheme.borderSlate),
        _accountTile(
          'Saved addresses',
          onTap: () => _showInfoSheet(
            'Saved Addresses',
            'Save your Home, Office, or frequent mall destinations for faster one-tap parking searches.',
            icon: Icons.location_on_outlined,
          ),
        ),
        const Divider(height: 1, color: SlotzaTheme.borderSlate),
        _accountTile(
          'App settings & language',
          onTap: () => Navigator.pushNamed(context, '/settings'),
        ),

        const SizedBox(height: 14),
        const Divider(height: 1, color: SlotzaTheme.borderSlate),

        _accountTile(
          'Host payouts & earnings',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OwnerEarningsScreen()),
          ),
        ),
        const Divider(height: 1, color: SlotzaTheme.borderSlate),
        _accountTile(
          'Payment methods',
          onTap: () => _showInfoSheet(
            'Payment Methods',
            'Slotza supports UPI (GPay, PhonePe, Paytm), Debit/Credit Cards, and instant booking checkout.',
            icon: Icons.account_balance_wallet_outlined,
          ),
        ),
        const Divider(height: 1, color: SlotzaTheme.borderSlate),
        _accountTile(
          'Payments & refunds',
          onTap: () => _showInfoSheet(
            'Payments & Refunds',
            'Cancellations made before your slot start time are processed automatically back to your original payment method within 3–5 business days.',
            icon: Icons.receipt_long_outlined,
          ),
        ),

        const SizedBox(height: 14),
        const Divider(height: 1, color: SlotzaTheme.borderSlate),

        _accountTile(
          'Terms and Conditions',
          onTap: () => _showInfoSheet(
            'Terms and Conditions',
            'Slotza connects vehicle owners with verified neighborhood parking hosts. Both hosts and parkers agree to respect booked time slots and property guidelines.',
            icon: Icons.description_outlined,
          ),
        ),
        const Divider(height: 1, color: SlotzaTheme.borderSlate),
        _accountTile(
          'Data protection',
          onTap: () => _showInfoSheet(
            'Data Protection',
            'Your phone number, vehicle registration, and booking history are encrypted and never shared publicly without your consent.',
            icon: Icons.shield_outlined,
          ),
        ),

        const Divider(height: 24, color: SlotzaTheme.borderSlate),

        InkWell(
          onTap: () => _confirmLogout(auth),
          borderRadius: BorderRadius.circular(10),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text(
              'Log out',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: SlotzaTheme.primaryGreen,
              ),
            ),
          ),
        ),
        InkWell(
          onTap: () => _showInfoSheet(
            'Close my account',
            'To permanently close your Slotza account and remove your listings, please cancel any active bookings first and contact support@slotza.in.',
            icon: Icons.person_off_outlined,
          ),
          borderRadius: BorderRadius.circular(10),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text(
              'Close my account',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: SlotzaTheme.roseRed,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _accountTile(
    String title, {
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: SlotzaTheme.slate900,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: SlotzaTheme.slate600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: SlotzaTheme.slate600,
            ),
          ],
        ),
      ),
    );
  }
}
