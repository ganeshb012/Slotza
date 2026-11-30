import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../services/i18n.dart';

class AddListingScreen extends StatefulWidget {
  final bool embedded;
  final VoidCallback? onPublished;
  const AddListingScreen({super.key, this.embedded = false, this.onPublished});

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _landmarkCtrl = TextEditingController();
  final _rateCtrl = TextEditingController(text: '25');
  final _slotsCtrl = TextEditingController(text: '1');
  double _lat = 18.5622;
  double _lng = 73.9167;
  String _parkingType = 'apartment';
  String _imageUrl = '/demo/residential-society.svg';
  bool _everyDay = true;
  String _availableDate = DateTime.now().toIso8601String().substring(0, 10);
  String _startTime = '06:00';
  String _endTime = '23:00';
  String _startDisplay = '06:00 AM';
  String _endDisplay = '11:00 PM';
  bool _submitting = false;
  bool _detectingGps = false;
  bool _gpsCaptured = false;
  bool _uploadingPhoto = false;
  bool _photoUploaded = false;

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Take Live Photo (Camera)', style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null) return;
    final picked = await ImagePicker().pickImage(source: source, imageQuality: 75);
    if (picked == null) return;
    setState(() => _uploadingPhoto = true);
    try {
      final bytes = await picked.readAsBytes();
      final url = await ApiService.uploadPhotoBytes(
        bytes,
        filename: picked.name.isNotEmpty ? picked.name : 'parking.jpg',
      );
      if (url.isNotEmpty && mounted) {
        setState(() {
          _imageUrl = url;
          _photoUploaded = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Parking photo uploaded!')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Photo upload failed: $e')));
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _detectGps() async {
    setState(() => _detectingGps = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please turn ON Location / GPS on your phone.')),
        );
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission denied. Please allow location in app settings.')),
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (!mounted) return;
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _gpsCaptured = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('GPS captured: ${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not fetch GPS: $e')),
      );
    } finally {
      if (mounted) setState(() => _detectingGps = false);
    }
  }

  Future<({String api24h, String display})?> _pickDigitalTime(String title, String current24h) async {
    final parts = current24h.split(':');
    int initH24 = int.tryParse(parts[0]) ?? 9;
    int initM = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    int period = initH24 >= 12 ? 1 : 0;
    int h12 = initH24 % 12;
    if (h12 == 0) h12 = 12;
    int minute = initM;

    return showDialog<({String api24h, String display})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final hStr = h12.toString().padLeft(2, '0');
          final mStr = minute.toString().padLeft(2, '0');
          final pStr = period == 0 ? 'AM' : 'PM';
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: SlotzaTheme.lightGreenBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$hStr : $mStr $pStr',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: SlotzaTheme.darkGreen),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 140,
                    child: Row(
                      children: [
                        Expanded(
                          child: CupertinoPicker(
                            itemExtent: 34,
                            scrollController: FixedExtentScrollController(initialItem: h12 - 1),
                            onSelectedItemChanged: (i) => setDlgState(() => h12 = i + 1),
                            children: List.generate(12, (i) => Center(child: Text((i + 1).toString().padLeft(2, '0')))),
                          ),
                        ),
                        const Text(':', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                        Expanded(
                          child: CupertinoPicker(
                            itemExtent: 34,
                            looping: true,
                            scrollController: FixedExtentScrollController(initialItem: minute),
                            onSelectedItemChanged: (i) => setDlgState(() => minute = i),
                            children: List.generate(60, (i) => Center(child: Text(i.toString().padLeft(2, '0')))),
                          ),
                        ),
                        Expanded(
                          child: CupertinoPicker(
                            itemExtent: 34,
                            scrollController: FixedExtentScrollController(initialItem: period),
                            onSelectedItemChanged: (i) => setDlgState(() => period = i),
                            children: const [Center(child: Text('AM')), Center(child: Text('PM'))],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          int h24 = h12 % 12;
                          if (period == 1) h24 += 12;
                          Navigator.pop(ctx, (
                            api24h: '${h24.toString().padLeft(2, '0')}:$mStr',
                            display: '$hStr:$mStr $pStr',
                          ));
                        },
                        child: const Text('Set Time'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await ApiService.post('/api/owners/listings', body: {
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'address': _addressCtrl.text.trim(),
        'landmark': _landmarkCtrl.text.trim(),
        'city': 'Pune',
        'latitude': _lat,
        'longitude': _lng,
        'parking_type': _parkingType,
        'vehicle_type': 'car_bike',
        'hourly_rate': double.tryParse(_rateCtrl.text) ?? 25.0,
        'total_slots': int.tryParse(_slotsCtrl.text) ?? 1,
        'image_url': _imageUrl,
        'amenities': ['CCTV', 'Gated Society', 'Security Guard'],
        'availability_slots': [
          {
            if (!_everyDay) 'available_date': _availableDate,
            if (_everyDay) 'day_of_week': 'all',
            'start_time': _startTime,
            'end_time': _endTime,
            'is_available': true,
          },
        ],
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Parking published! Anyone nearby can book it now.')),
      );
      if (widget.embedded && widget.onPublished != null) {
        widget.onPublished!();
      } else {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<AuthProvider>().language;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: Text(SlotzaI18n.t(lang, 'publishTitle')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          TextField(controller: _titleCtrl, decoration: InputDecoration(labelText: SlotzaI18n.t(lang, 'parkingTitle'))),
          const SizedBox(height: 10),
          TextField(controller: _descCtrl, maxLines: 2, decoration: InputDecoration(labelText: SlotzaI18n.t(lang, 'description'))),
          const SizedBox(height: 10),
          TextField(controller: _addressCtrl, decoration: InputDecoration(labelText: SlotzaI18n.t(lang, 'fullAddress'))),
          const SizedBox(height: 10),
          TextField(controller: _landmarkCtrl, decoration: InputDecoration(labelText: SlotzaI18n.t(lang, 'nearbyLandmark'))),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: TextField(controller: _rateCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: SlotzaI18n.t(lang, 'hourlyRate')))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: _slotsCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: SlotzaI18n.t(lang, 'totalSlots')))),
            ],
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _parkingType,
            decoration: InputDecoration(labelText: SlotzaI18n.t(lang, 'parkingType')),
            items: const [
              DropdownMenuItem(value: 'apartment', child: Text('Apartment')),
              DropdownMenuItem(value: 'covered', child: Text('Covered')),
              DropdownMenuItem(value: 'open', child: Text('Open')),
              DropdownMenuItem(value: 'commercial', child: Text('Commercial')),
            ],
            onChanged: (v) => setState(() => _parkingType = v ?? 'apartment'),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SlotzaTheme.borderSlate),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Available Date & Hours', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Every Day'),
                      selected: _everyDay,
                      onSelected: (_) => setState(() => _everyDay = true),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(_everyDay ? 'Specific Date' : 'Date: $_availableDate'),
                      selected: !_everyDay,
                      onSelected: (_) async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 90)),
                        );
                        if (picked != null) {
                          setState(() {
                            _everyDay = false;
                            _availableDate = picked.toIso8601String().substring(0, 10);
                          });
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final res = await _pickDigitalTime('Available From', _startTime);
                          if (res != null) {
                            setState(() {
                              _startTime = res.api24h;
                              _startDisplay = res.display;
                            });
                          }
                        },
                        child: Text('From: $_startDisplay', style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final res = await _pickDigitalTime('Available Until', _endTime);
                          if (res != null) {
                            setState(() {
                              _endTime = res.api24h;
                              _endDisplay = res.display;
                            });
                          }
                        },
                        child: Text('To: $_endDisplay', style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _detectingGps ? null : _detectGps,
                  icon: _detectingGps
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : Icon(_gpsCaptured ? Icons.gps_fixed : Icons.my_location),
                  label: Text(_gpsCaptured ? 'GPS Captured ✓' : 'Use GPS'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _uploadingPhoto ? null : _pickPhoto,
                  icon: _uploadingPhoto
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : Icon(_photoUploaded ? Icons.check_circle_outline : Icons.camera_alt),
                  label: Text(_photoUploaded ? 'Photo Added ✓' : 'Upload Photo'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _submitting ? null : _submit,
            child: Text(_submitting ? 'Publishing...' : 'Publish Parking Listing'),
          ),
        ],
      ),
    );
  }
}
