import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../models/booking.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../widgets/state_views.dart';

class BookingDetailsScreen extends StatefulWidget {
  static final Map<int, ({String date, String? start, String? end, String? startDisplay, String? endDisplay})> _savedSelections = {};

  static void clearSavedSelection(int listingId) {
    _savedSelections.remove(listingId);
  }

  const BookingDetailsScreen({super.key});

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  int? _listingId;
  String _date = DateTime.now().toIso8601String().substring(0, 10);
  String? _start;
  String? _end;
  String? _startDisplay;
  String? _endDisplay;
  final _vehicleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  CostPreview? _preview;
  bool _loading = false;
  String _error = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_listingId == null) {
      _listingId = ModalRoute.of(context)?.settings.arguments as int?;
      _vehicleCtrl.text = context.read<AuthProvider>().user?.vehicleNumber ?? '';
      if (_listingId != null) {
        final saved = BookingDetailsScreen._savedSelections[_listingId!];
        if (saved != null) {
          _date = saved.date;
          _start = saved.start;
          _end = saved.end;
          _startDisplay = saved.startDisplay;
          _endDisplay = saved.endDisplay;
          if (_start != null && _end != null) {
            _loadPreview();
          }
        }
      }
    }
  }

  void _persistSelection() {
    if (_listingId != null) {
      BookingDetailsScreen._savedSelections[_listingId!] = (
        date: _date,
        start: _start,
        end: _end,
        startDisplay: _startDisplay,
        endDisplay: _endDisplay,
      );
    }
  }

  Future<({String api24h, String display})?> _showDigitalTimePicker(String title, {String? current24h}) async {
    final now = TimeOfDay.now();
    int initHour24 = now.hour;
    int initMinute = now.minute;
    if (current24h != null && current24h.contains(':')) {
      final parts = current24h.split(':');
      initHour24 = int.tryParse(parts[0]) ?? now.hour;
      initMinute = int.tryParse(parts[1]) ?? now.minute;
    }

    int selectedPeriod = initHour24 >= 12 ? 1 : 0; // 0 = AM, 1 = PM
    int selectedHour12 = initHour24 % 12;
    if (selectedHour12 == 0) selectedHour12 = 12;
    int selectedMinute = initMinute;
    int selectedSecond = 0;

    return showDialog<({String api24h, String display})>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDlgState) {
            final hStr = selectedHour12.toString().padLeft(2, '0');
            final mStr = selectedMinute.toString().padLeft(2, '0');
            final sStr = selectedSecond.toString().padLeft(2, '0');
            final pStr = selectedPeriod == 0 ? 'AM' : 'PM';

            return Dialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: SlotzaTheme.slate900),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      decoration: BoxDecoration(
                        color: SlotzaTheme.lightGreenBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: Text(
                        '$hStr : $mStr : $sStr $pStr',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: SlotzaTheme.darkGreen,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 150,
                      child: Row(
                        children: [
                          Expanded(
                            child: CupertinoPicker(
                              itemExtent: 36,
                              scrollController: FixedExtentScrollController(initialItem: selectedHour12 - 1),
                              onSelectedItemChanged: (idx) => setDlgState(() => selectedHour12 = idx + 1),
                              children: List.generate(
                                12,
                                (i) => Center(
                                  child: Text(
                                    (i + 1).toString().padLeft(2, '0'),
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const Text(':', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                          Expanded(
                            child: CupertinoPicker(
                              itemExtent: 36,
                              looping: true,
                              scrollController: FixedExtentScrollController(initialItem: selectedMinute),
                              onSelectedItemChanged: (idx) => setDlgState(() => selectedMinute = idx),
                              children: List.generate(
                                60,
                                (i) => Center(
                                  child: Text(
                                    i.toString().padLeft(2, '0'),
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const Text(':', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                          Expanded(
                            child: CupertinoPicker(
                              itemExtent: 36,
                              looping: true,
                              scrollController: FixedExtentScrollController(initialItem: selectedSecond),
                              onSelectedItemChanged: (idx) => setDlgState(() => selectedSecond = idx),
                              children: List.generate(
                                60,
                                (i) => Center(
                                  child: Text(
                                    i.toString().padLeft(2, '0'),
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: CupertinoPicker(
                              itemExtent: 36,
                              scrollController: FixedExtentScrollController(initialItem: selectedPeriod),
                              onSelectedItemChanged: (idx) => setDlgState(() => selectedPeriod = idx),
                              children: const [
                                Center(child: Text('AM', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                                Center(child: Text('PM', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            int hour24 = selectedHour12 % 12;
                            if (selectedPeriod == 1) hour24 += 12;
                            final api24h = '${hour24.toString().padLeft(2, '0')}:$mStr';
                            final display = '$hStr:$mStr:$sStr $pStr';
                            Navigator.pop(ctx, (api24h: api24h, display: display));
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
        );
      },
    );
  }

  Future<void> _loadPreview() async {
    if (_listingId == null || _start == null || _end == null) return;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final raw = await ApiService.post('/api/bookings/preview', body: {
        'listing_id': _listingId,
        'booking_date': _date,
        'start_time': _start,
        'end_time': _end,
      }) as Map<String, dynamic>;
      setState(() => _preview = CostPreview.fromJson(raw));
    } catch (e) {
      setState(() {
        _error = e.toString();
        _preview = null;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Booking Details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: SlotzaTheme.borderSlate),
            ),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Parking Date', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  subtitle: Text(_date, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  trailing: const Icon(Icons.calendar_today, color: SlotzaTheme.primaryGreen),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 90)),
                    );
                    if (picked != null) {
                      setState(() {
                        _date = picked.toIso8601String().substring(0, 10);
                      });
                      _persistSelection();
                      _loadPreview();
                    }
                  },
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await _showDigitalTimePicker('Select Start Time', current24h: _start);
                          if (picked != null) {
                            setState(() {
                              _start = picked.api24h;
                              _startDisplay = picked.display;
                            });
                            _persistSelection();
                            _loadPreview();
                          }
                        },
                        child: Text(
                          _startDisplay == null ? 'Select Start Time' : 'Start: $_startDisplay',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await _showDigitalTimePicker('Select End Time', current24h: _end);
                          if (picked != null) {
                            setState(() {
                              _end = picked.api24h;
                              _endDisplay = picked.display;
                            });
                            _persistSelection();
                            _loadPreview();
                          }
                        },
                        child: Text(
                          _endDisplay == null ? 'Select End Time' : 'End: $_endDisplay',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(controller: _vehicleCtrl, decoration: const InputDecoration(labelText: 'Vehicle Number')),
                const SizedBox(height: 12),
                TextField(controller: _notesCtrl, decoration: const InputDecoration(labelText: 'Notes for Owner (Optional)')),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_start == null || _end == null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: SlotzaTheme.borderSlate),
              ),
              child: const Row(
                children: [
                  Icon(Icons.access_time_rounded, color: SlotzaTheme.primaryGreen, size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Select your start and end time above to check slot availability and view the fare summary.',
                      style: TextStyle(fontSize: 13, color: SlotzaTheme.slate600, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            )
          else if (_loading)
            const LoadingView(message: 'Calculating cost & availability...')
          else if (_error.isNotEmpty)
            ErrorView(message: _error, onRetry: _loadPreview)
          else if (_preview != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_preview!.listingTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(_preview!.availabilityMessage, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _preview!.isAvailable ? SlotzaTheme.primaryGreen : SlotzaTheme.roseRed)),
                  const Divider(height: 20),
                  const Text(
                    'Fare Summary',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: SlotzaTheme.slate900),
                  ),
                  const SizedBox(height: 8),
                  _row('Base Parking Fare (${_preview!.durationHours} hrs × ₹${_preview!.hourlyRate})', '₹${_preview!.baseAmount}'),
                  _row('Convenience & Processing Fee', '₹${_preview!.processingFee.toStringAsFixed(_preview!.processingFee % 1 == 0 ? 0 : 2)}'),
                  const Divider(height: 18),
                  _row('Net Payable Amount', '₹${_preview!.totalAmount}', bold: true),
                ],
              ),
            ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (_preview != null && _preview!.isAvailable && !_loading)
                  ? () => Navigator.pushNamed(context, '/payment', arguments: {
                        'listing_id': _listingId,
                        'booking_date': _date,
                        'start_time': _start,
                        'end_time': _end,
                        'vehicle_number': _vehicleCtrl.text.trim(),
                        'notes': _notesCtrl.text.trim(),
                        'preview': _preview,
                      })
                  : null,
              child: const Text('Continue to Simulated Payment'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: TextStyle(fontSize: bold ? 14 : 12, fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
          Text(v, style: TextStyle(fontSize: bold ? 16 : 12, fontWeight: bold ? FontWeight.w900 : FontWeight.w700, color: bold ? SlotzaTheme.primaryGreen : null)),
        ],
      ),
    );
  }
}
