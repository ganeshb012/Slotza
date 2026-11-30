import 'package:flutter/material.dart';
import '../models/parking_listing.dart';
import '../services/api_service.dart';
import '../widgets/state_views.dart';

class EditListingScreen extends StatefulWidget {
  const EditListingScreen({super.key});

  @override
  State<EditListingScreen> createState() => _EditListingScreenState();
}

class _EditListingScreenState extends State<EditListingScreen> {
  int? _id;
  bool _loading = true;
  bool _saving = false;
  bool _isActive = true;
  final _titleCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _rateCtrl = TextEditingController();
  final _slotsCtrl = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_id == null) {
      _id = ModalRoute.of(context)?.settings.arguments as int?;
      if (_id != null) _load();
    }
  }

  Future<void> _load() async {
    try {
      final raw = await ApiService.get('/api/parking/$_id') as Map<String, dynamic>;
      final item = ParkingListing.fromJson(raw);
      _titleCtrl.text = item.title;
      _addressCtrl.text = item.address;
      _rateCtrl.text = item.hourlyRate.round().toString();
      _slotsCtrl.text = item.totalSlots.toString();
      _isActive = item.isActive;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ApiService.put('/api/owners/listings/$_id', body: {
        'title': _titleCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'hourly_rate': double.tryParse(_rateCtrl.text) ?? 25,
        'total_slots': int.tryParse(_slotsCtrl.text) ?? 1,
        'is_active': _isActive,
      });
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Listing')),
      body: _loading
          ? const LoadingView(message: 'Loading listing...')
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
                const SizedBox(height: 10),
                TextField(controller: _addressCtrl, decoration: const InputDecoration(labelText: 'Address')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _rateCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Hourly Rate (₹)'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: _slotsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Slots'))),
                  ],
                ),
                SwitchListTile(
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                  title: const Text('Listing Active'),
                ),
                const SizedBox(height: 14),
                ElevatedButton(onPressed: _saving ? null : _save, child: const Text('Save Changes')),
              ],
            ),
    );
  }
}
