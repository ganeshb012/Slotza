import { Capacitor } from '@capacitor/core';
import { SpeechRecognition } from '@capacitor-community/speech-recognition';
import { TextToSpeech } from '@capacitor-community/text-to-speech';

const LANG_MAP = {
  en: 'en-IN',
  hi: 'hi-IN',
  mr: 'mr-IN',
};

// Keep reference so Chromium does not GC active utterances mid-speech
let activeUtterance = null;
let cachedVoices = [];

if (typeof window !== 'undefined' && 'speechSynthesis' in window) {
  const refreshVoices = () => {
    try {
      cachedVoices = window.speechSynthesis.getVoices() || [];
    } catch {
      cachedVoices = [];
    }
  };
  refreshVoices();
  window.speechSynthesis.onvoiceschanged = refreshVoices;
}

export function getSpeechLangCode(lang = 'en') {
  return LANG_MAP[lang] || 'en-IN';
}

export function isNativePlatform() {
  try {
    return Capacitor.isNativePlatform();
  } catch {
    return false;
  }
}

/**
 * Must be called synchronously inside a user tap/click handler so Chrome / Android
 * preserves audio playback permission after async API or mic callbacks.
 */
export function primeSpeechSynthesis() {
  if (isNativePlatform()) return;
  if (typeof window !== 'undefined' && 'speechSynthesis' in window) {
    try {
      const synth = window.speechSynthesis;
      cachedVoices = synth.getVoices() || cachedVoices;
      synth.resume();
      if (!synth.speaking) {
        const unlock = new SpeechSynthesisUtterance(' ');
        unlock.volume = 0;
        unlock.rate = 10;
        synth.speak(unlock);
      }
    } catch {
      // ignore
    }
  }
}

export async function startVoiceRecognition({
  language = 'en',
  onResult,
  onError,
  onEnd,
}) {
  const speechLang = getSpeechLangCode(language);

  if (isNativePlatform()) {
    try {
      const avail = await SpeechRecognition.available();
      if (!avail.available) {
        onError?.('Speech recognition service is unavailable on this device.');
        onEnd?.();
        return () => {};
      }
      const perm = await SpeechRecognition.checkPermissions();
      if (perm.speechRecognition !== 'granted') {
        const req = await SpeechRecognition.requestPermissions();
        if (req.speechRecognition !== 'granted') {
          onError?.('Microphone permission was denied. Please use text input.');
          onEnd?.();
          return () => {};
        }
      }
      const res = await SpeechRecognition.start({
        language: speechLang,
        maxResults: 1,
        prompt: 'Speak to Slotza AI',
        partialResults: false,
        popup: false,
      });
      const transcript = res?.matches?.[0] || '';
      if (transcript) {
        onResult?.(transcript);
      } else {
        onError?.('Could not catch that clearly. Please try again or type.');
      }
      onEnd?.();
      return async () => {
        try {
          await SpeechRecognition.stop();
        } catch {
          // ignore
        }
      };
    } catch (err) {
      onError?.(err?.message || 'Native speech recognition error. Please use text input.');
      onEnd?.();
      return () => {};
    }
  }

  // Browser Web Speech API checks
  if (typeof window !== 'undefined' && !window.isSecureContext) {
    onError?.(
      `Microphone is disabled on insecure HTTP (${window.location.origin}). On your laptop, open http://localhost:5173 instead.`
    );
    onEnd?.();
    return () => {};
  }

  const WebSR = window.SpeechRecognition || window.webkitSpeechRecognition;
  if (!WebSR) {
    onError?.('Voice input is not supported in this browser. Open in Google Chrome or use text input.');
    onEnd?.();
    return () => {};
  }

  if (navigator.mediaDevices?.getUserMedia) {
    try {
      const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
      stream.getTracks().forEach((t) => t.stop());
    } catch (err) {
      if (err?.name === 'NotFoundError' || err?.name === 'DevicesNotFoundError') {
        onError?.('No microphone found on this device. Plug in a mic or type below.');
      } else {
        onError?.(
          'Microphone permission is blocked. Open http://localhost:5173 in Chrome AND check Windows Settings → Privacy → Microphone is ON.'
        );
      }
      onEnd?.();
      return () => {};
    }
  }

  const recognition = new WebSR();
  recognition.lang = speechLang;
  recognition.interimResults = false;
  recognition.maxAlternatives = 1;

  recognition.onresult = (event) => {
    const transcript = event.results?.[0]?.[0]?.transcript || '';
    if (transcript) {
      onResult?.(transcript);
    }
  };

  recognition.onerror = (event) => {
    if (event.error === 'not-allowed' || event.error === 'service-not-allowed') {
      onError?.(
        'Speech service not permitted. Use Google Chrome on http://localhost:5173 and ensure Windows Microphone access is enabled.'
      );
    } else if (event.error === 'no-speech') {
      onError?.('No speech detected. Tap retry or type your message.');
    } else if (event.error === 'network') {
      onError?.('Browser speech recognition requires internet access to Google speech servers.');
    } else {
      onError?.(`Voice recognition unavailable (${event.error}). Use text input below.`);
    }
    onEnd?.();
  };

  recognition.onend = () => {
    onEnd?.();
  };

  try {
    recognition.start();
  } catch (err) {
    onError?.(err?.message || 'Unable to start microphone.');
    onEnd?.();
  }

  return () => {
    try {
      recognition.stop();
    } catch {
      // ignore
    }
  };
}

function pickBestVoice(voices, language, speechLang) {
  if (!voices || voices.length === 0) return null;
  // Prefer local OS voices (localService=true) because remote Chrome voices often fail silently
  const localVoices = voices.filter((v) => v.localService);
  const pool = localVoices.length > 0 ? localVoices : voices;

  return (
    pool.find((v) => v.lang.toLowerCase() === speechLang.toLowerCase()) ||
    pool.find((v) => v.lang.toLowerCase().startsWith(language.toLowerCase())) ||
    voices.find((v) => v.lang.toLowerCase().startsWith(language.toLowerCase())) ||
    (language === 'en' ? pool.find((v) => v.lang.toLowerCase().startsWith('en')) || pool[0] : null)
  );
}

export async function speakText(text, language = 'en', onSpeechError = null) {
  if (!text) return { spoken: false, reason: 'Empty text' };
  const speechLang = getSpeechLangCode(language);

  if (isNativePlatform()) {
    try {
      await TextToSpeech.stop();
      await TextToSpeech.speak({
        text,
        lang: speechLang,
        rate: 1.0,
        pitch: 1.0,
        volume: 1.0,
        category: 'ambient',
      });
      return { spoken: true };
    } catch (err) {
      return { spoken: false, reason: err?.message || 'Device TTS unavailable for this language' };
    }
  }

  if (typeof window !== 'undefined' && 'speechSynthesis' in window) {
    try {
      const synth = window.speechSynthesis;
      if (synth.speaking || synth.pending) {
        synth.cancel();
      }
      synth.resume();

      const voices = synth.getVoices();
      if (voices?.length) cachedVoices = voices;
      const chosen = pickBestVoice(cachedVoices, language, speechLang);

      const utterance = new SpeechSynthesisUtterance(text);
      utterance.lang = chosen?.lang || speechLang;
      utterance.volume = 1.0;
      utterance.rate = 1.0;
      utterance.pitch = 1.0;
      if (chosen) {
        utterance.voice = chosen;
      }

      activeUtterance = utterance;
      utterance.onend = () => {
        if (activeUtterance === utterance) activeUtterance = null;
      };
      utterance.onerror = (ev) => {
        if (activeUtterance === utterance) activeUtterance = null;
        if (ev?.error && ev.error !== 'interrupted' && ev.error !== 'canceled') {
          onSpeechError?.(`Speech output blocked (${ev.error}). Check system volume or browser audio.`);
        }
      };

      // Speak synchronously without an extra await when invoked from a button tap
      synth.speak(utterance);

      return {
        spoken: true,
        voiceWarning:
          !chosen && language !== 'en'
            ? `Device voice for ${language.toUpperCase()} not installed; using default browser voice.`
            : null,
      };
    } catch (err) {
      return { spoken: false, reason: err?.message || 'Speech synthesis failed' };
    }
  }

  return { spoken: false, reason: 'Speech synthesis is unsupported on this device.' };
}

export async function stopSpeaking() {
  activeUtterance = null;
  if (isNativePlatform()) {
    try {
      await TextToSpeech.stop();
    } catch {
      // ignore
    }
  }
  if (typeof window !== 'undefined' && 'speechSynthesis' in window) {
    window.speechSynthesis.cancel();
  }
}
