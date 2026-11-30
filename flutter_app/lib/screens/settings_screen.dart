import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../services/auth_provider.dart';
import '../services/i18n.dart';
import '../services/speech_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SpeechService _speech = SpeechService();
  String? _selectedLang;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final activeLang = _selectedLang ?? auth.language;
    final hasChanged = activeLang != auth.language;

    return Scaffold(
      appBar: AppBar(title: Text(SlotzaI18n.t(auth.language, 'settingsLanguage'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            SlotzaI18n.t(auth.language, 'appLanguageHeader'),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: SlotzaTheme.slate600),
          ),
          const SizedBox(height: 8),
          ...SlotzaI18n.languages.map((l) {
            final code = l['code']!;
            final active = activeLang == code;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Radio<String>(
                  value: code,
                  groupValue: activeLang,
                  activeColor: SlotzaTheme.primaryGreen,
                  onChanged: (v) => setState(() => _selectedLang = v!),
                ),
                title: Text(l['native']!, style: TextStyle(fontWeight: active ? FontWeight.w800 : FontWeight.w600)),
                subtitle: Text('${l['label']} (${l['speech']})', style: const TextStyle(fontSize: 12)),
                trailing: TextButton(
                  onPressed: () => _speech.speak('Slotza voice assistant is ready.', code),
                  child: const Text('Test TTS'),
                ),
                onTap: () => setState(() => _selectedLang = code),
              ),
            );
          }),
          if (hasChanged) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving
                    ? null
                    : () async {
                        setState(() => _saving = true);
                        await auth.changeLanguage(activeLang);
                        if (!context.mounted) return;
                        setState(() => _saving = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(SlotzaI18n.t(activeLang, 'languageSaved'))),
                        );
                        Navigator.pop(context);
                      },
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(SlotzaI18n.t(activeLang, 'save')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
