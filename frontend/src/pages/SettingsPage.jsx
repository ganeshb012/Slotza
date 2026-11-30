import React, { useState } from 'react';
import { Globe, Server, Volume2 } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import { useAuth } from '../context/AuthContext';
import { getDefaultApiBase, setCustomApiBase } from '../services/api';
import { LANGUAGES } from '../utils/i18n';
import { speakText } from '../utils/speech';

export default function SettingsPage() {
  const { language, changeLanguage } = useAuth();
  const [ttsEnabled, setTtsEnabled] = useState(() => localStorage.getItem('slotza_tts') !== '0');
  const [apiUrl, setApiUrl] = useState(() => getDefaultApiBase());
  const [statusMsg, setStatusMsg] = useState('');

  function toggleTts(next) {
    setTtsEnabled(next);
    localStorage.setItem('slotza_tts', next ? '1' : '0');
  }

  async function testVoice(langCode) {
    const samples = {
      en: 'Hello! Slotza voice assistant is ready.',
      hi: 'नमस्ते! स्लॉट्ज़ा वॉयस असिस्टेंट तैयार है।',
      mr: 'नमस्कार! स्लॉट्झा व्हॉइस असिस्टंट तयार आहे.',
    };
    const res = await speakText(samples[langCode] || samples.en, langCode);
    setStatusMsg(res.voiceWarning || (res.spoken ? 'Played speech test.' : res.reason));
  }

  function saveApiServer(e) {
    e.preventDefault();
    setCustomApiBase(apiUrl);
    setStatusMsg(apiUrl ? `API base URL saved: ${apiUrl}` : 'Reset API URL to default proxy.');
  }

  return (
    <MobileLayout title="Settings & Language" subtitle="Voice, language & mobile backend" showBack>
      <div className="space-y-4">
        {statusMsg && (
          <div className="p-3 rounded-xl bg-emerald-50 border border-emerald-200 text-xs font-semibold text-emerald-900">
            {statusMsg}
          </div>
        )}

        <div className="p-4 rounded-2xl bg-white border border-slate-200 shadow-xs space-y-3">
          <div className="flex items-center gap-2 text-xs font-extrabold text-slate-900 uppercase tracking-wide">
            <Globe className="w-4 h-4 text-emerald-600" />
            App &amp; Assistant Language
          </div>
          <div className="space-y-2">
            {LANGUAGES.map((l) => {
              const active = language === l.code;
              return (
                <div
                  key={l.code}
                  className={`p-3 rounded-xl border flex items-center justify-between ${
                    active ? 'bg-emerald-50 border-emerald-500' : 'border-slate-200'
                  }`}
                >
                  <button
                    type="button"
                    onClick={() => changeLanguage(l.code)}
                    className="text-left flex-1"
                  >
                    <div className="text-sm font-bold text-slate-900">{l.native}</div>
                    <div className="text-[11px] text-slate-500">{l.label} ({l.speechCode})</div>
                  </button>
                  <button
                    type="button"
                    onClick={() => testVoice(l.code)}
                    className="px-2.5 py-1 rounded-lg bg-white border border-slate-200 text-[11px] font-semibold text-slate-700"
                  >
                    Test TTS
                  </button>
                </div>
              );
            })}
          </div>
          <p className="text-[11px] text-slate-500">
            Note: Voice recognition and spoken TTS quality for Hindi &amp; Marathi depend on your device&apos;s installed speech engine; text chat always works across all languages.
          </p>
        </div>

        <div className="p-4 rounded-2xl bg-white border border-slate-200 shadow-xs flex items-center justify-between">
          <div className="flex items-center gap-2.5">
            <Volume2 className="w-5 h-5 text-emerald-600" />
            <div>
              <div className="text-sm font-bold text-slate-900">Spoken AI Replies (TTS)</div>
              <div className="text-[11px] text-slate-500">Auto-speak assistant responses aloud</div>
            </div>
          </div>
          <input
            type="checkbox"
            checked={ttsEnabled}
            onChange={(e) => toggleTts(e.target.checked)}
            className="w-5 h-5 accent-emerald-600"
          />
        </div>

        <form onSubmit={saveApiServer} className="p-4 rounded-2xl bg-white border border-slate-200 shadow-xs space-y-2.5">
          <div className="flex items-center gap-2 text-xs font-extrabold text-slate-900 uppercase tracking-wide">
            <Server className="w-4 h-4 text-emerald-600" />
            Backend API URL (For Physical Phone)
          </div>
          <p className="text-[11px] text-slate-500">
            Leave empty for web dev proxy. On a physical Android phone, enter your PC&apos;s LAN IP (e.g. http://192.168.1.10:8000).
          </p>
          <input
            type="url"
            value={apiUrl}
            onChange={(e) => setApiUrl(e.target.value)}
            placeholder="http://192.168.1.10:8000"
            className="w-full px-3 py-2 rounded-xl border border-slate-200 text-xs"
          />
          <button type="submit" className="w-full py-2.5 rounded-xl bg-slate-900 text-white text-xs font-bold">
            Save Server URL
          </button>
        </form>
      </div>
    </MobileLayout>
  );
}
