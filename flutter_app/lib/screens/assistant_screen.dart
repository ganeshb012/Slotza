import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../models/assistant_models.dart';
import '../models/booking.dart';
import '../models/parking_listing.dart';
import '../services/api_service.dart';
import '../services/auth_provider.dart';
import '../services/i18n.dart';
import '../services/speech_service.dart';
import '../widgets/parking_card.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final SpeechService _speech = SpeechService();
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  final List<AssistantChatEntry> _messages = [];
  int? _conversationId;
  bool _sending = false;
  bool _listening = false;
  String _voiceError = '';
  List<String> _suggestions = [
    'Find parking near Phoenix Mall for three hours under ₹100.',
    'Show apartment parking near hospital',
    'Check my bookings',
  ];

  @override
  void initState() {
    super.initState();
    _startNewChat();
  }

  @override
  void dispose() {
    _speech.stopSpeaking();
    _speech.stopListening();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _startNewChat() {
    setState(() {
      _conversationId = null;
      _voiceError = '';
      _messages
        ..clear()
        ..add(
          AssistantChatEntry(
            id: 'welcome-${DateTime.now().millisecondsSinceEpoch}',
            role: 'assistant',
            content:
                'Hi! I am Slotza AI. Start a new conversation — ask me to find parking, check bookings, or publish your unused space.',
          ),
        );
    });
  }

  Future<void> _loadConversation(int convoId) async {
    try {
      final res = await ApiService.get('/api/assistant/history?conversation_id=$convoId') as Map<String, dynamic>;
      final msgs = res['messages'] as List<dynamic>? ?? [];
      setState(() {
        _conversationId = res['conversation_id'] as int?;
        _messages.clear();
        for (final m in msgs) {
          final map = m as Map<String, dynamic>;
          _messages.add(AssistantChatEntry(
            id: map['id'].toString(),
            role: (map['role'] ?? 'assistant') as String,
            content: (map['content'] ?? '') as String,
            intent: map['intent'] as String?,
            inputMode: (map['input_mode'] ?? 'text') as String,
          ));
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _openHistorySheet() async {
    List<Map<String, dynamic>> convos = [];
    String loadErr = '';
    try {
      final res = await ApiService.get('/api/assistant/conversations') as Map<String, dynamic>;
      convos = (res['conversations'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (e) {
      loadErr = e.toString();
    }

    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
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
                            Text('Chat History', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                            Text('Previous Slotza AI conversations', style: TextStyle(fontSize: 12, color: SlotzaTheme.slate600)),
                          ],
                        ),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _startNewChat();
                          },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('New Chat', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (loadErr.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(loadErr, style: const TextStyle(color: SlotzaTheme.roseRed, fontSize: 12)),
                      )
                    else if (convos.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            'No past conversations yet.',
                            style: TextStyle(color: SlotzaTheme.slate600, fontSize: 13),
                          ),
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.5),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: convos.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, idx) {
                            final c = convos[idx];
                            final cid = c['id'] as int;
                            final isCurrent = cid == _conversationId;
                            return ListTile(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(
                                  color: isCurrent ? SlotzaTheme.primaryGreen : SlotzaTheme.borderSlate,
                                ),
                              ),
                              tileColor: isCurrent ? SlotzaTheme.lightGreenBg : Colors.white,
                              leading: const Icon(Icons.chat_bubble_outline, color: SlotzaTheme.primaryGreen, size: 20),
                              title: Text(
                                (c['title'] ?? 'Slotza AI Chat') as String,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              subtitle: Text(
                                '${c['message_count'] ?? 0} messages',
                                style: const TextStyle(fontSize: 11, color: SlotzaTheme.slate600),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18, color: SlotzaTheme.slate400),
                                onPressed: () async {
                                  final chatTitle = (c['title'] ?? 'this chat').toString();
                                  final confirmed = await showDialog<bool>(
                                    context: ctx,
                                    builder: (dlgCtx) => AlertDialog(
                                      backgroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                      title: const Text(
                                        'Delete chat?',
                                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SlotzaTheme.slate900),
                                      ),
                                      content: Text(
                                        'Are you sure you want to delete "$chatTitle"? This cannot be undone.',
                                        style: const TextStyle(fontSize: 14, color: SlotzaTheme.slate600, height: 1.4),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(dlgCtx, false),
                                          child: const Text('Cancel', style: TextStyle(color: SlotzaTheme.slate600, fontWeight: FontWeight.w700)),
                                        ),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: SlotzaTheme.roseRed,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                                          ),
                                          onPressed: () => Navigator.pop(dlgCtx, true),
                                          child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.w700)),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirmed != true) return;
                                  try {
                                    await ApiService.delete('/api/assistant/conversations/$cid');
                                    setSheetState(() {
                                      convos.removeWhere((e) => e['id'] == cid);
                                    });
                                    if (cid == _conversationId) {
                                      _startNewChat();
                                    }
                                  } catch (_) {}
                                },
                              ),
                              onTap: () {
                                Navigator.pop(ctx);
                                _loadConversation(cid);
                              },
                            );
                          },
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

  void _clearPendingActions() {
    for (int i = 0; i < _messages.length; i++) {
      final entry = _messages[i];
      if (entry.pendingAction != null) {
        _messages[i] = AssistantChatEntry(
          id: entry.id,
          role: entry.role,
          content: entry.content,
          intent: entry.intent,
          inputMode: entry.inputMode,
          listings: entry.listings,
          bookings: entry.bookings,
          earnings: entry.earnings,
          pendingAction: null,
        );
      }
    }
  }

  Future<void> _sendMessage(String text, {String inputMode = 'text', PendingAssistantAction? confirmAction}) async {
    if (_sending) return;
    final trimmed = text.trim();
    if (trimmed.isEmpty && confirmAction == null) return;

    if (_listening) {
      setState(() => _listening = false);
      await _speech.stopListening();
    }

    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    if (confirmAction == null) {
      setState(() {
        _messages.add(AssistantChatEntry(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          role: 'user',
          content: trimmed,
          inputMode: inputMode,
        ));
        _inputCtrl.clear();
      });
    } else {
      setState(_clearPendingActions);
    }

    setState(() {
      _sending = true;
      _voiceError = '';
    });

    try {
      final resp = await ApiService.post('/api/assistant/chat', body: {
        'message': confirmAction != null ? 'Confirm ${confirmAction.actionType}' : trimmed,
        'input_mode': inputMode,
        'language': auth.language,
        'conversation_id': _conversationId,
        if (confirmAction != null) 'confirm_action': confirmAction.toJson(),
      }) as Map<String, dynamic>;

      _conversationId = resp['conversation_id'] as int?;
      if (resp['suggestions'] != null) {
        _suggestions = List<String>.from(resp['suggestions'] as List);
      }

      final listings = (resp['listings'] as List<dynamic>? ?? [])
          .map((e) => ParkingListing.fromJson(e as Map<String, dynamic>))
          .toList();
      final bookings = (resp['bookings'] as List<dynamic>? ?? [])
          .map((e) => BookingModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final pending = resp['pending_action'] != null
          ? PendingAssistantAction.fromJson(resp['pending_action'] as Map<String, dynamic>)
          : null;

      final reply = (resp['reply'] ?? '') as String;
      setState(() {
        if (resp['executed_action'] != null) {
          _clearPendingActions();
        }
        _messages.add(AssistantChatEntry(
          id: '${DateTime.now().millisecondsSinceEpoch}-bot',
          role: 'assistant',
          content: reply,
          intent: resp['intent'] as String?,
          listings: listings,
          bookings: bookings,
          earnings: resp['earnings'] as Map<String, dynamic>?,
          pendingAction: pending,
        ));
      });
    } catch (e) {
      setState(() {
        _messages.add(AssistantChatEntry(
          id: '${DateTime.now().millisecondsSinceEpoch}-err',
          role: 'assistant',
          content: 'Error: $e',
        ));
      });
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        Future.delayed(const Duration(milliseconds: 100), () {
          if (_scrollCtrl.hasClients) {
            _scrollCtrl.animateTo(
              _scrollCtrl.position.maxScrollExtent,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
          }
        });
      }
    }
  }

  Future<void> _toggleMic() async {
    final auth = context.read<AuthProvider>();
    if (_listening) {
      await _speech.stopListening();
      setState(() => _listening = false);
      return;
    }
    setState(() {
      _listening = true;
      _voiceError = '';
    });
    await _speech.startListening(
      language: auth.language,
      onPartialResult: (partial) {
        if (!mounted || !_listening) return;
        setState(() {
          _inputCtrl.text = partial;
          _inputCtrl.selection = TextSelection.fromPosition(
            TextPosition(offset: _inputCtrl.text.length),
          );
        });
      },
      onResult: (transcript) {
        if (!mounted || !_listening) return;
        setState(() {
          _inputCtrl.text = transcript;
          _inputCtrl.selection = TextSelection.fromPosition(
            TextPosition(offset: _inputCtrl.text.length),
          );
          _listening = false;
        });
      },
      onError: (err) {
        if (mounted) {
          setState(() {
            _voiceError = err;
            _listening = false;
          });
        }
      },
      onDone: () {
        if (mounted) setState(() => _listening = false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: SlotzaTheme.slateBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 4,
        title: const Text(
          'Slotza AI',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: SlotzaTheme.slate900,
            letterSpacing: -0.3,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: SlotzaTheme.borderSlate),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded, color: SlotzaTheme.slate900),
            tooltip: 'Chat History',
            onPressed: _openHistorySheet,
          ),
          IconButton(
            icon: const Icon(Icons.add_comment_outlined, color: SlotzaTheme.slate900),
            tooltip: 'New Chat',
            onPressed: _startNewChat,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(14),
              itemCount: _messages.length,
              itemBuilder: (_, idx) {
                final m = _messages[idx];
                final isUser = m.role == 'user';
                return Column(
                  crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.84),
                      decoration: BoxDecoration(
                        color: isUser ? SlotzaTheme.primaryGreen : Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(18),
                          topRight: const Radius.circular(18),
                          bottomLeft: Radius.circular(isUser ? 18 : 6),
                          bottomRight: Radius.circular(isUser ? 6 : 18),
                        ),
                        border: isUser ? null : Border.all(color: SlotzaTheme.borderSlate),
                        boxShadow: isUser ? null : SlotzaTheme.softShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!isUser)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.auto_awesome_rounded, size: 13, color: SlotzaTheme.primaryGreen),
                                    SizedBox(width: 5),
                                    Text(
                                      'SLOTZA AI',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: SlotzaTheme.primaryGreen,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    InkWell(
                                      onTap: () => _speech.speak(m.content, auth.language),
                                      child: const Icon(Icons.volume_up_rounded, size: 17, color: SlotzaTheme.slate600),
                                    ),
                                    const SizedBox(width: 10),
                                    InkWell(
                                      onTap: () => _speech.stopSpeaking(),
                                      child: const Icon(Icons.stop_circle_outlined, size: 17, color: SlotzaTheme.slate600),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          if (!isUser) const SizedBox(height: 6),
                          Text(
                            m.content,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              color: isUser ? Colors.white : SlotzaTheme.slate900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...m.listings.take(3).map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ParkingCard(
                              listing: item,
                              compact: true,
                              onViewDetails: () => Navigator.pushNamed(context, '/parking-details', arguments: item.id),
                              onBook: () => Navigator.pushNamed(context, '/book', arguments: item.id),
                            ),
                          ),
                        ),
                    if (m.pendingAction != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Confirmation Required', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                            Text(m.pendingAction!.summary, style: const TextStyle(fontSize: 12)),
                            const SizedBox(height: 8),
                            if (m.pendingAction!.actionType == 'BOOK_PARKING')
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ElevatedButton.icon(
                                    onPressed: () {
                                      final updated = PendingAssistantAction(
                                        actionType: m.pendingAction!.actionType,
                                        summary: m.pendingAction!.summary,
                                        payload: {...m.pendingAction!.payload, 'payment_method': 'upi_sim'},
                                      );
                                      _sendMessage('', confirmAction: updated);
                                    },
                                    icon: const Icon(Icons.qr_code_2_rounded, size: 16),
                                    label: const Text('Pay via UPI'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      final updated = PendingAssistantAction(
                                        actionType: m.pendingAction!.actionType,
                                        summary: m.pendingAction!.summary,
                                        payload: {...m.pendingAction!.payload, 'payment_method': 'card_sim'},
                                      );
                                      _sendMessage('', confirmAction: updated);
                                    },
                                    icon: const Icon(Icons.credit_card_rounded, size: 16),
                                    label: const Text('Card'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () {
                                      final updated = PendingAssistantAction(
                                        actionType: m.pendingAction!.actionType,
                                        summary: m.pendingAction!.summary,
                                        payload: {...m.pendingAction!.payload, 'payment_method': 'wallet_sim'},
                                      );
                                      _sendMessage('', confirmAction: updated);
                                    },
                                    icon: const Icon(Icons.account_balance_wallet_outlined, size: 16),
                                    label: const Text('Wallet'),
                                  ),
                                ],
                              )
                            else if (m.pendingAction!.actionType == 'CREATE_LISTING')
                              _ListingDraftControls(
                                action: m.pendingAction!,
                                onPublish: (updated) => _sendMessage('', confirmAction: updated),
                              )
                            else
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () => _sendMessage('', confirmAction: m.pendingAction),
                                  child: const Text('Confirm & Save'),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          if (_sending) const LinearProgressIndicator(color: SlotzaTheme.primaryGreen),
          if (_voiceError.isNotEmpty)
            Container(
              width: double.infinity,
              color: const Color(0xFFFFF1F2),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(_voiceError, style: const TextStyle(fontSize: 11, color: Color(0xFF9F1239))),
            ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: _suggestions
                  .map((s) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: SlotzaTheme.borderSlate),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                          label: Text(
                            s,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: SlotzaTheme.slate900),
                          ),
                          onPressed: () => _sendMessage(s),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              border: const Border(top: BorderSide(color: SlotzaTheme.borderSlate)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (v) => _sendMessage(v),
                    decoration: InputDecoration(
                      hintText: _listening
                          ? 'Listening...'
                          : SlotzaI18n.t(auth.language, 'typeRequest'),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Builder(
                  builder: (_) {
                    final hasText = _inputCtrl.text.trim().isNotEmpty;
                    return IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: !hasText && _listening
                            ? SlotzaTheme.roseRed
                            : SlotzaTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(46, 46),
                      ),
                      onPressed: _sending
                          ? null
                          : (hasText
                              ? () => _sendMessage(_inputCtrl.text)
                              : _toggleMic),
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 160),
                        child: Icon(
                          hasText
                              ? Icons.send_rounded
                              : (_listening ? Icons.mic_off_rounded : Icons.mic_rounded),
                          key: ValueKey('${hasText}_$_listening'),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ListingDraftControls extends StatefulWidget {
  final PendingAssistantAction action;
  final void Function(PendingAssistantAction updated) onPublish;

  const _ListingDraftControls({
    required this.action,
    required this.onPublish,
  });

  @override
  State<_ListingDraftControls> createState() => _ListingDraftControlsState();
}

class _ListingDraftControlsState extends State<_ListingDraftControls> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _societyWingCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _notesCtrl;
  double? _lat;
  double? _lng;
  String? _imageUrl;
  bool _fetchingGps = false;
  bool _uploadingPhoto = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final p = widget.action.payload;
    _titleCtrl = TextEditingController(text: (p['title'] ?? '').toString());
    _societyWingCtrl = TextEditingController();
    _addressCtrl = TextEditingController(text: (p['address'] ?? '').toString());
    _notesCtrl = TextEditingController();
    _lat = (p['latitude'] as num?)?.toDouble();
    _lng = (p['longitude'] as num?)?.toDouble();
    _imageUrl = p['image_url'] as String?;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _societyWingCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchGps() async {
    setState(() {
      _fetchingGps = true;
      _error = null;
    });
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever || perm == LocationPermission.denied) {
        setState(() => _error = 'Location permission denied.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
      });
    } catch (e) {
      setState(() => _error = 'Could not fetch GPS: $e');
    } finally {
      if (mounted) setState(() => _fetchingGps = false);
    }
  }

  Future<void> _pickAndUploadPhoto() async {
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
    setState(() {
      _uploadingPhoto = true;
      _error = null;
    });
    try {
      final bytes = await picked.readAsBytes();
      final url = await ApiService.uploadPhotoBytes(
        bytes,
        filename: picked.name.isNotEmpty ? picked.name : 'parking.jpg',
      );
      if (mounted) setState(() => _imageUrl = url);
    } catch (e) {
      if (mounted) setState(() => _error = 'Photo upload failed: $e');
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _submit() {
    final society = _societyWingCtrl.text.trim();
    final addr = _addressCtrl.text.trim();
    if (society.isEmpty || addr.isEmpty) {
      setState(() => _error = 'Please enter Society/Wing name and Full Address.');
      return;
    }
    final fullAddress = '$society, $addr';
    final notes = _notesCtrl.text.trim();
    final title = _titleCtrl.text.trim().isNotEmpty
        ? _titleCtrl.text.trim()
        : (widget.action.payload['title'] ?? 'My Parking Space').toString();
    final updated = PendingAssistantAction(
      actionType: widget.action.actionType,
      summary: widget.action.summary,
      payload: {
        ...widget.action.payload,
        'title': title,
        'address': fullAddress,
        'landmark': society,
        if (notes.isNotEmpty) 'description': notes,
        if (_lat != null) 'latitude': _lat,
        if (_lng != null) 'longitude': _lng,
        if (_imageUrl != null) 'image_url': _imageUrl,
      },
    );
    widget.onPublish(updated);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _titleCtrl,
          decoration: const InputDecoration(
            labelText: 'Parking Title',
            isDense: true,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _societyWingCtrl,
          decoration: const InputDecoration(
            labelText: 'Society Name & Wing (e.g. Green Park, Wing B)',
            isDense: true,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _addressCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Full Address & Landmark',
            isDense: true,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _notesCtrl,
          decoration: const InputDecoration(
            labelText: 'Additional Info (e.g. Basement P1, Slot 12)',
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _fetchingGps ? null : _fetchGps,
              icon: _fetchingGps
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(_lat != null ? Icons.gps_fixed : Icons.my_location, size: 16),
              label: Text(
                _lat != null
                    ? 'GPS (${_lat!.toStringAsFixed(4)}, ${_lng!.toStringAsFixed(4)}) ✓'
                    : 'Use Current GPS',
              ),
            ),
            OutlinedButton.icon(
              onPressed: _uploadingPhoto ? null : _pickAndUploadPhoto,
              icon: _uploadingPhoto
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(_imageUrl != null ? Icons.check_circle_outline : Icons.camera_alt_outlined, size: 16),
              label: Text(_imageUrl != null ? 'Photo Uploaded ✓' : 'Upload Photo'),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(_error!, style: const TextStyle(fontSize: 11, color: SlotzaTheme.roseRed, fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _submit,
            child: const Text('Confirm & Publish'),
          ),
        ),
      ],
    );
  }
}
