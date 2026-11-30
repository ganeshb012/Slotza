import React, { useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { CheckCircle2, Mic, MicOff, RotateCcw, Send, Sparkles, Square, Volume2, VolumeX } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import ParkingCard from '../components/ParkingCard';
import { useAuth } from '../context/AuthContext';
import { apiRequest } from '../services/api';
import { LANGUAGES, t } from '../utils/i18n';
import { primeSpeechSynthesis, speakText, startVoiceRecognition, stopSpeaking } from '../utils/speech';

export default function AssistantPage() {
  const { user, language, changeLanguage } = useAuth();
  const navigate = useNavigate();

  const [messages, setMessages] = useState([]);
  const [conversationId, setConversationId] = useState(null);
  const [input, setInput] = useState('');
  const [sending, setSending] = useState(false);
  const [listening, setListening] = useState(false);
  const [voiceError, setVoiceError] = useState('');
  const [ttsEnabled, setTtsEnabled] = useState(() => localStorage.getItem('slotza_tts') !== '0');
  const [ttsNotice, setTtsNotice] = useState('');
  const [suggestions, setSuggestions] = useState(() =>
    user?.role === 'owner'
      ? [
          'How much did I earn this week?',
          'I want to rent my parking space tomorrow from 2 PM to 6 PM for ₹25 per hour.',
          'Show my incoming bookings',
        ]
      : [
          'Find parking near Phoenix Mall for three hours under ₹100.',
          'Show apartment parking near hospital',
          'Check my bookings',
        ]
  );

  const stopRecRef = useRef(null);
  const endRef = useRef(null);

  useEffect(() => {
    apiRequest('/api/assistant/history')
      .then((res) => {
        if (res.conversation_id) setConversationId(res.conversation_id);
        if (res.messages?.length) {
          setMessages(res.messages);
        } else {
          setMessages([
            {
              id: 'welcome',
              role: 'assistant',
              content:
                user?.role === 'owner'
                  ? 'Hi! I am Slotza AI. Ask me about your weekly earnings, bookings, or speak to create a new parking listing.'
                  : 'Hi! I am Slotza AI. Tap the mic or type to find parking, filter by budget, check bookings, or reserve a spot.',
            },
          ]);
        }
      })
      .catch(() => {});

    return () => {
      stopSpeaking();
      stopRecRef.current?.();
    };
  }, [user?.role]);

  useEffect(() => {
    endRef.current?.scrollIntoView({ behavior: 'smooth' });
  }, [messages, sending]);

  async function sendToBackend(text, inputMode = 'text', confirmAction = null) {
    const trimmed = text.trim();
    if (!trimmed && !confirmAction) return;

    // Prime browser speech synthesis during the user click/submit gesture
    if (ttsEnabled) {
      primeSpeechSynthesis();
    }

    if (!confirmAction) {
      setMessages((prev) => [...prev, { id: Date.now(), role: 'user', content: trimmed, input_mode: inputMode }]);
      setInput('');
    }
    setSending(true);
    setVoiceError('');
    setTtsNotice('');

    try {
      const resp = await apiRequest('/api/assistant/chat', {
        method: 'POST',
        body: {
          message: confirmAction ? `Confirm ${confirmAction.action_type}` : trimmed,
          input_mode: inputMode,
          language,
          conversation_id: conversationId,
          confirm_action: confirmAction,
        },
      });
      setConversationId(resp.conversation_id);
      if (resp.suggestions?.length) setSuggestions(resp.suggestions);

      const botEntry = {
        id: `${Date.now()}-bot`,
        role: 'assistant',
        content: resp.reply,
        intent: resp.intent,
        entities: resp.entities,
        listings: resp.listings,
        bookings: resp.bookings,
        earnings: resp.earnings,
        pending_action: resp.pending_action,
        executed_action: resp.executed_action,
      };
      setMessages((prev) => [...prev, botEntry]);

      if (ttsEnabled) {
        const ttsRes = await speakText(resp.reply, resp.language || language, (errMsg) =>
          setTtsNotice(errMsg)
        );
        if (ttsRes?.voiceWarning) setTtsNotice(ttsRes.voiceWarning);
        else if (!ttsRes?.spoken && ttsRes?.reason) setTtsNotice(ttsRes.reason);
      }
    } catch (err) {
      setMessages((prev) => [
        ...prev,
        { id: `${Date.now()}-err`, role: 'assistant', content: `Error: ${err.message}` },
      ]);
    } finally {
      setSending(false);
    }
  }

  async function toggleMic() {
    if (ttsEnabled) {
      primeSpeechSynthesis();
    }
    if (listening) {
      await stopRecRef.current?.();
      setListening(false);
      return;
    }
    setVoiceError('');
    setListening(true);
    stopRecRef.current = await startVoiceRecognition({
      language,
      onResult: (transcript) => {
        setListening(false);
        sendToBackend(transcript, 'voice');
      },
      onError: (msg) => {
        setVoiceError(msg);
        setListening(false);
      },
      onEnd: () => {
        setListening(false);
      },
    });
  }

  function toggleTts() {
    const next = !ttsEnabled;
    setTtsEnabled(next);
    localStorage.setItem('slotza_tts', next ? '1' : '0');
    if (!next) stopSpeaking();
  }

  return (
    <MobileLayout
      title="Slotza AI"
      subtitle="Voice + Text Assistant"
      showBack
      rightSlot={
        <div className="flex items-center gap-1">
          <select
            value={language}
            onChange={(e) => changeLanguage(e.target.value)}
            className="px-2 py-1 rounded-lg bg-slate-100 text-[11px] font-bold text-slate-800 border border-slate-200"
            aria-label="Assistant language"
          >
            {LANGUAGES.map((l) => (
              <option key={l.code} value={l.code}>
                {l.code.toUpperCase()}
              </option>
            ))}
          </select>
          <button
            onClick={toggleTts}
            className={`w-8 h-8 rounded-xl flex items-center justify-center ${
              ttsEnabled ? 'bg-emerald-50 text-emerald-700' : 'bg-slate-100 text-slate-500'
            }`}
            aria-label="Toggle speech output"
          >
            {ttsEnabled ? <Volume2 className="w-4 h-4" /> : <VolumeX className="w-4 h-4" />}
          </button>
        </div>
      }
    >
      <div className="flex flex-col h-full space-y-3">
        {ttsNotice && (
          <div className="px-3 py-2 rounded-xl bg-amber-50 border border-amber-200 text-[11px] text-amber-900">
            {ttsNotice}
          </div>
        )}

        <div className="space-y-3 pb-2">
          {messages.map((m) => (
            <div key={m.id} className={`flex flex-col ${m.role === 'user' ? 'items-end' : 'items-start'}`}>
              <div
                className={`max-w-[88%] rounded-2xl px-3.5 py-2.5 text-xs leading-relaxed shadow-xs ${
                  m.role === 'user'
                    ? 'bg-emerald-600 text-white rounded-br-sm'
                    : 'bg-white border border-slate-200 text-slate-800 rounded-bl-sm'
                }`}
              >
                {m.role === 'assistant' && (
                  <div className="flex items-center justify-between gap-2 mb-1">
                    <span className="inline-flex items-center gap-1 text-[10px] font-extrabold text-emerald-700">
                      <Sparkles className="w-3 h-3" /> SLOTZA AI {m.intent ? `• ${m.intent}` : ''}
                    </span>
                    <div className="flex items-center gap-1">
                      <button
                        onClick={async () => {
                          primeSpeechSynthesis();
                          setTtsNotice('');
                          const res = await speakText(m.content, language, (errMsg) =>
                            setTtsNotice(errMsg)
                          );
                          if (res?.voiceWarning) setTtsNotice(res.voiceWarning);
                          else if (!res?.spoken && res?.reason) setTtsNotice(res.reason);
                        }}
                        className="p-1 rounded hover:bg-slate-100 text-slate-500"
                        title="Replay speech"
                      >
                        <Volume2 className="w-3.5 h-3.5" />
                      </button>
                      <button
                        onClick={() => stopSpeaking()}
                        className="p-1 rounded hover:bg-slate-100 text-slate-500"
                        title="Stop speech"
                      >
                        <Square className="w-3 h-3" />
                      </button>
                    </div>
                  </div>
                )}
                {m.role === 'user' && m.input_mode === 'voice' && (
                  <div className="text-[10px] text-emerald-100 mb-0.5 flex items-center gap-1">
                    <Mic className="w-3 h-3" /> Voice transcript
                  </div>
                )}
                <p>{m.content}</p>
              </div>

              {m.listings?.length > 0 && (
                <div className="w-full space-y-2 mt-2">
                  {m.listings.slice(0, 3).map((item) => (
                    <ParkingCard
                      key={item.id}
                      listing={item}
                      compact
                      onBookClick={(l) => navigate(`/book/${l.id}`)}
                    />
                  ))}
                </div>
              )}

              {m.earnings && (
                <div className="w-full mt-2 p-3.5 rounded-2xl bg-emerald-50 border border-emerald-200 text-xs space-y-1">
                  <div className="font-extrabold text-emerald-900">Live Owner Earnings</div>
                  <div className="flex justify-between">
                    <span>Net Total</span>
                    <span className="font-extrabold">₹{m.earnings.total_net_earnings}</span>
                  </div>
                  <div className="flex justify-between">
                    <span>This Week</span>
                    <span className="font-bold">₹{m.earnings.this_week_earnings}</span>
                  </div>
                </div>
              )}

              {m.bookings?.length > 0 && (
                <div className="w-full space-y-1.5 mt-2">
                  {m.bookings.slice(0, 3).map((b) => (
                    <div key={b.id} className="p-3 rounded-xl bg-white border border-slate-200 text-xs flex justify-between items-center">
                      <div>
                        <div className="font-bold text-slate-900">{b.listing_title}</div>
                        <div className="text-[11px] text-slate-500">{b.booking_date} • {b.start_time}–{b.end_time}</div>
                      </div>
                      <span className="font-bold text-emerald-700 capitalize">{b.status}</span>
                    </div>
                  ))}
                </div>
              )}

              {m.pending_action && (
                <div className="w-full mt-2 p-3.5 rounded-2xl bg-amber-50 border border-amber-200 space-y-2">
                  <div className="text-xs font-extrabold text-amber-950">Confirmation Required</div>
                  <div className="text-xs text-amber-900">{m.pending_action.summary}</div>
                  <button
                    onClick={() => sendToBackend('', 'text', m.pending_action)}
                    className="w-full py-2 rounded-xl bg-emerald-600 text-white text-xs font-bold flex items-center justify-center gap-1.5"
                  >
                    <CheckCircle2 className="w-4 h-4" /> Confirm &amp; Save
                  </button>
                </div>
              )}
            </div>
          ))}

          {sending && (
            <div className="text-xs text-slate-500 italic px-2">Slotza AI is querying live database...</div>
          )}
          <div ref={endRef} />
        </div>

        <div className="flex gap-1.5 overflow-x-auto pb-1 no-scrollbar">
          {suggestions.map((s) => (
            <button
              key={s}
              onClick={() => sendToBackend(s, 'text')}
              className="px-3 py-1.5 rounded-full bg-white border border-emerald-200 text-[11px] font-semibold text-emerald-800 whitespace-nowrap hover:bg-emerald-50"
            >
              {s}
            </button>
          ))}
        </div>

        {voiceError && (
          <div className="p-2.5 rounded-xl bg-rose-50 border border-rose-200 flex items-center justify-between gap-2 text-[11px] text-rose-800">
            <span>{voiceError}</span>
            <button onClick={toggleMic} className="px-2 py-1 rounded-lg bg-rose-600 text-white font-bold flex items-center gap-1 shrink-0">
              <RotateCcw className="w-3 h-3" /> Retry
            </button>
          </div>
        )}

        <div className="sticky bottom-0 bg-slate-50 pt-1">
          {listening && (
            <div className="mb-2 p-2.5 rounded-xl bg-emerald-600 text-white text-xs font-bold flex items-center justify-between">
              <span className="flex items-center gap-2">
                <span className="w-2.5 h-2.5 rounded-full bg-white animate-ping" />
                {t(language, 'listening')} ({language.toUpperCase()})
              </span>
              <button onClick={toggleMic} className="px-2.5 py-1 rounded-lg bg-white/20 text-[11px]">
                Stop
              </button>
            </div>
          )}

          <form
            onSubmit={(e) => {
              e.preventDefault();
              sendToBackend(input, 'text');
            }}
            className="flex items-center gap-2 bg-white p-1.5 rounded-2xl border border-slate-200 shadow-sm"
          >
            <div className="relative">
              {listening && <span className="absolute inset-0 rounded-xl bg-emerald-500 mic-pulse" />}
              <button
                type="button"
                onClick={toggleMic}
                className={`relative w-10 h-10 rounded-xl flex items-center justify-center transition ${
                  listening ? 'bg-rose-600 text-white' : 'bg-emerald-50 text-emerald-700 hover:bg-emerald-100'
                }`}
                aria-label="Voice input"
              >
                {listening ? <MicOff className="w-5 h-5" /> : <Mic className="w-5 h-5" />}
              </button>
            </div>

            <input
              type="text"
              value={input}
              onChange={(e) => setInput(e.target.value)}
              placeholder={t(language, 'typeRequest')}
              className="flex-1 bg-transparent text-xs text-slate-900 placeholder:text-slate-400 focus:outline-none px-1"
            />

            <button
              type="submit"
              disabled={!input.trim() || sending}
              className="w-10 h-10 rounded-xl bg-emerald-600 hover:bg-emerald-700 disabled:opacity-40 text-white flex items-center justify-center transition"
              aria-label="Send message"
            >
              <Send className="w-4 h-4" />
            </button>
          </form>
        </div>
      </div>
    </MobileLayout>
  );
}
