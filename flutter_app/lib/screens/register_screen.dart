import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _vehicleCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String _role = 'customer';
  String _language = 'en';
  bool _submitting = false;
  String _error = '';
  bool _initDone = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initDone) {
      final arg = ModalRoute.of(context)?.settings.arguments;
      if (arg is String && (arg == 'owner' || arg == 'customer')) {
        _role = arg;
      }
      _initDone = true;
    }
  }

  Future<void> _submit() async {
    setState(() {
      _error = '';
      _submitting = true;
    });
    try {
      await context.read<AuthProvider>().register({
        'name': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'password': _passwordCtrl.text,
        'role': _role,
        'preferred_language': _language,
        'vehicle_number': _role == 'customer' ? _vehicleCtrl.text.trim().toUpperCase() : null,
      });
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/main', (_) => false);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            if (_error.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFFFF1F2), borderRadius: BorderRadius.circular(12)),
                child: Text(_error, style: const TextStyle(color: Color(0xFF9F1239), fontSize: 12)),
              ),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    selected: _role == 'customer',
                    label: const Text('Customer'),
                    onSelected: (_) => setState(() => _role = 'customer'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    selected: _role == 'owner',
                    label: const Text('Parking Owner'),
                    onSelected: (_) => setState(() => _role = 'owner'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
            const SizedBox(height: 12),
            TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone')),
            if (_role == 'customer') ...[
              const SizedBox(height: 12),
              TextField(controller: _vehicleCtrl, decoration: const InputDecoration(labelText: 'Vehicle Number (Optional)')),
            ],
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _language,
              decoration: const InputDecoration(labelText: 'Language'),
              items: const [
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'hi', child: Text('हिन्दी')),
                DropdownMenuItem(value: 'mr', child: Text('मराठी')),
              ],
              onChanged: (v) => setState(() => _language = v ?? 'en'),
            ),
            const SizedBox(height: 12),
            TextField(controller: _passwordCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password (min 6 chars)')),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: Text(_submitting ? 'Creating...' : 'Register & Continue'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
