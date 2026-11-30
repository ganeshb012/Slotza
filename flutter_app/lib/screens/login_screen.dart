import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/theme.dart';
import '../services/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String _authMode = 'mobile'; // 'mobile' | 'email'
  String _step = 'phone'; // 'phone' | 'otp' | 'profile'
  String _regKind = 'otp'; // 'otp' | 'google'

  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _vehicleCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  String _normalizedPhone = '';
  String _demoOtpBanner = '';
  bool _isExistingUser = false;
  int _resendSeconds = 0;
  Timer? _timer;
  String _verificationToken = '';
  String _selectedGoogleEmail = '';
  String _role = 'customer';
  String _language = 'en';

  List<Map<String, String>> _savedGoogleAccounts = [];
  String _error = '';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadSavedGoogle();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _nameCtrl.dispose();
    _vehicleCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSavedGoogle() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('slotza_google_accounts');
    if (raw != null) {
      try {
        final decoded = (jsonDecode(raw) as List)
            .map((e) => Map<String, String>.from(e as Map))
            .toList();
        if (mounted) setState(() => _savedGoogleAccounts = decoded);
      } catch (_) {}
    }
  }

  Future<void> _rememberGoogle(String email, String name) async {
    final clean = email.trim().toLowerCase();
    final updated = [
      {'email': clean, 'name': name},
      ..._savedGoogleAccounts.where((a) => a['email'] != clean),
    ].take(4).toList();
    setState(() => _savedGoogleAccounts = updated);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('slotza_google_accounts', jsonEncode(updated));
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _resendSeconds = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendSeconds <= 1) {
        t.cancel();
        if (mounted) setState(() => _resendSeconds = 0);
      } else {
        if (mounted) setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _sendOtp([String? overrideDigits]) async {
    final digits = (overrideDigits ?? _phoneCtrl.text).replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) {
      setState(() => _error = 'Please enter a valid 10-digit mobile number.');
      return;
    }
    setState(() {
      _error = '';
      _submitting = true;
    });
    try {
      final res = await context.read<AuthProvider>().sendOtp(digits);
      _normalizedPhone = (res['phone'] ?? '+91$digits') as String;
      _isExistingUser = (res['is_existing_user'] ?? false) as bool;
      _demoOtpBanner = (res['demo_otp'] ?? '') as String;
      _otpCtrl.clear();
      _startTimer();
      setState(() => _step = 'otp');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otpCtrl.text.trim();
    if (code.length != 6) {
      setState(() => _error = 'Enter the 6-digit OTP.');
      return;
    }
    setState(() {
      _error = '';
      _submitting = true;
    });
    try {
      final res = await context.read<AuthProvider>().verifyOtp(_normalizedPhone, code);
      if (!mounted) return;
      if (res['requires_registration'] == true) {
        _regKind = 'otp';
        _verificationToken = res['verification_token'] as String;
        setState(() => _step = 'profile');
      } else {
        Navigator.pushReplacementNamed(context, '/main');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _handleGoogleTap() async {
    setState(() => _error = '');
    try {
      final gsi = GoogleSignIn(scopes: ['email', 'profile']);
      final account = await gsi.signIn();
      if (account != null) {
        final auth = await account.authentication;
        if (auth.idToken != null) {
          await _finishGoogleBackend({'id_token': auth.idToken});
          return;
        }
        await _finishGoogleBackend({
          'email': account.email,
          'name': account.displayName ?? account.email.split('@').first,
        });
        return;
      }
    } catch (_) {
      // Fall through to built-in Gmail Account Chooser when Google Play Services OAuth isn't configured
    }
    if (!mounted) return;
    _showBuiltInGoogleChooser();
  }

  Future<void> _finishGoogleBackend(Map<String, dynamic> payload) async {
    setState(() {
      _error = '';
      _submitting = true;
    });
    try {
      final res = await context.read<AuthProvider>().googleSignIn(payload);
      final email = (res['email'] ?? '') as String;
      final name = (res['name'] ?? '') as String;
      await _rememberGoogle(email, name);
      if (!mounted) return;
      if (res['requires_registration'] == true) {
        _regKind = 'google';
        _selectedGoogleEmail = email;
        _verificationToken = res['verification_token'] as String;
        _nameCtrl.text = name;
        setState(() => _step = 'profile');
      } else {
        Navigator.pushReplacementNamed(context, '/main');
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showBuiltInGoogleChooser() {
    final gmailCtrl = TextEditingController();
    final gnameCtrl = TextEditingController();
    bool showForm = _savedGoogleAccounts.isEmpty;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Choose a Google account', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                          Text('to continue to Slotza', style: TextStyle(fontSize: 12, color: SlotzaTheme.slate600)),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ..._savedGoogleAccounts.map(
                    (acct) => ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: SlotzaTheme.borderSlate),
                      ),
                      leading: CircleAvatar(
                        backgroundColor: SlotzaTheme.primaryGreen,
                        child: Text(
                          (acct['name'] ?? 'G')[0].toUpperCase(),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                        ),
                      ),
                      title: Text(acct['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      subtitle: Text(acct['email'] ?? '', style: const TextStyle(fontSize: 12)),
                      onTap: () {
                        Navigator.pop(ctx);
                        _finishGoogleBackend({'email': acct['email'], 'name': acct['name']});
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (!showForm)
                    OutlinedButton.icon(
                      onPressed: () => setModalState(() => showForm = true),
                      icon: const Icon(Icons.add),
                      label: const Text('Use another Gmail account'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
                    )
                  else
                    Column(
                      children: [
                        TextField(
                          controller: gmailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(labelText: 'Gmail Address', hintText: 'yourname@gmail.com'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: gnameCtrl,
                          decoration: const InputDecoration(labelText: 'Display Name', hintText: 'Your Full Name'),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _finishGoogleBackend({
                                'email': gmailCtrl.text.trim(),
                                'name': gnameCtrl.text.trim(),
                              });
                            },
                            child: const Text('Continue with this Gmail'),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _completeProfile() async {
    if (_nameCtrl.text.trim().length < 2) {
      setState(() => _error = 'Please enter your full name.');
      return;
    }
    setState(() {
      _error = '';
      _submitting = true;
    });
    try {
      final payload = {
        'verification_token': _verificationToken,
        'name': _nameCtrl.text.trim(),
        'role': _role,
        'preferred_language': _language,
        'vehicle_number': _role == 'customer' ? _vehicleCtrl.text.trim().toUpperCase() : null,
      };
      final auth = context.read<AuthProvider>();
      if (_regKind == 'google') {
        await auth.completeGoogleRegistration(payload);
      } else {
        await auth.completeOtpRegistration(payload);
      }
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/main');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _emailLogin() async {
    setState(() {
      _error = '';
      _submitting = true;
    });
    try {
      await context.read<AuthProvider>().login(_emailCtrl.text.trim(), _passwordCtrl.text);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/main');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: !(_authMode == 'mobile' && _step == 'phone'),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_authMode == 'mobile' && _step == 'phone')
                Stack(
                  children: [
                    Image.asset(
                      'assets/demo/slotza-hero-parking.jpg',
                      height: 225,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 12,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: SlotzaTheme.primaryGreen,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              alignment: Alignment.center,
                              child: const Text('S', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
                            ),
                            const SizedBox(width: 6),
                            const Text('Slotza', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Slotza', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: SlotzaTheme.primaryGreen)),
                      if (_authMode == 'mobile' && _step != 'phone')
                        TextButton.icon(
                          onPressed: () => setState(() {
                            _error = '';
                            _step = 'phone';
                          }),
                          icon: const Icon(Icons.arrow_back, size: 16),
                          label: const Text('Back'),
                        ),
                    ],
                  ),
                ),

              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_error.isNotEmpty)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFECDD3)),
                        ),
                        child: Text(_error, style: const TextStyle(fontSize: 12, color: Color(0xFF9F1239), fontWeight: FontWeight.w600)),
                      ),

                    if (_authMode == 'mobile' && _step == 'phone') ...[
                      const Text('Welcome to Slotza', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: SlotzaTheme.borderSlate),
                            ),
                            child: const Text('🇮🇳  +91', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              maxLength: 10,
                              decoration: const InputDecoration(
                                counterText: '',
                                hintText: 'Mobile number',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _submitting ? null : () => _sendOtp(),
                          child: Text(_submitting ? 'Sending OTP...' : 'Continue'),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Row(
                          children: [
                            Expanded(child: Divider(color: SlotzaTheme.borderSlate)),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Text('or', style: TextStyle(fontSize: 12, color: SlotzaTheme.slate400)),
                            ),
                            Expanded(child: Divider(color: SlotzaTheme.borderSlate)),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton(
                          onPressed: _submitting ? null : _handleGoogleTap,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF1F1F1F),
                            side: const BorderSide(color: Color(0xFFDADCE0), width: 1.2),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SvgPicture.string(
                                '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">'
                                '<path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/>'
                                '<path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/>'
                                '<path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/>'
                                '<path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/>'
                                '</svg>',
                                width: 20,
                                height: 20,
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'Continue with Google',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1F1F1F),
                                  letterSpacing: 0.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'By proceeding, you consent to receive a verification OTP inside Slotza or sign in with your Google Gmail account.',
                        style: TextStyle(fontSize: 11, color: SlotzaTheme.slate600),
                      ),
                    ],

                    if (_authMode == 'mobile' && _step == 'otp') ...[
                      const Text('Verify OTP', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(
                        'Enter the 6-digit code sent to $_normalizedPhone ${_isExistingUser ? "(Welcome back!)" : "(New registration)"}',
                        style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _otpCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 8),
                        decoration: const InputDecoration(counterText: '', hintText: '• • • • • •'),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _submitting ? null : _verifyOtp,
                          child: Text(_submitting ? 'Verifying...' : 'Verify & Continue'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _resendSeconds > 0 ? 'Resend in ${_resendSeconds}s' : "Didn't receive OTP?",
                            style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600),
                          ),
                          TextButton(
                            onPressed: _resendSeconds > 0 || _submitting ? null : () => _sendOtp(),
                            child: const Text('Resend OTP'),
                          ),
                        ],
                      ),
                    ],

                    if (_authMode == 'mobile' && _step == 'profile') ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD1FAE5),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _regKind == 'google' ? 'Google Verified ✓' : 'Phone Verified ✓',
                          style: const TextStyle(color: Color(0xFF065F46), fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text('Complete your profile', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                      Text(
                        'Set up your account for ${_regKind == "google" ? _selectedGoogleEmail : _normalizedPhone}',
                        style: const TextStyle(fontSize: 12, color: SlotzaTheme.slate600),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(labelText: 'Full Name'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _vehicleCtrl,
                        decoration: const InputDecoration(labelText: 'Vehicle Number (Optional)', hintText: 'MH12AB1234'),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _language,
                        decoration: const InputDecoration(labelText: 'Preferred Language'),
                        items: const [
                          DropdownMenuItem(value: 'en', child: Text('English')),
                          DropdownMenuItem(value: 'hi', child: Text('हिन्दी (Hindi)')),
                          DropdownMenuItem(value: 'mr', child: Text('मराठी (Marathi)')),
                        ],
                        onChanged: (v) => setState(() => _language = v ?? 'en'),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _submitting ? null : _completeProfile,
                          child: Text(_submitting ? 'Creating Account...' : 'Create Account & Start'),
                        ),
                      ),
                    ],

                    if (_authMode == 'email') ...[
                      const Text('Sign in with Email', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(labelText: 'Email Address'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passwordCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(labelText: 'Password'),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _submitting ? null : _emailLogin,
                          child: Text(_submitting ? 'Signing in...' : 'Sign In'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: () => setState(() {
                              _authMode = 'mobile';
                              _step = 'phone';
                            }),
                            child: const Text('Back to Mobile OTP'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(context, '/role-select'),
                            child: const Text('Register with Email'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
