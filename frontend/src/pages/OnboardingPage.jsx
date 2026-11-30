import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ArrowRight, IndianRupee, MapPin, Mic } from 'lucide-react';

const SLIDES = [
  {
    icon: MapPin,
    badge: 'Smart Discovery',
    title: 'Never circle the block for parking again',
    body: 'Discover unused residential apartment bays and commercial spots near malls, hospitals, and stations.',
  },
  {
    icon: Mic,
    badge: 'Voice + Text AI',
    title: 'Just ask Slotza AI in English, Hindi, or Marathi',
    body: 'Say "Find parking near Phoenix Mall for 3 hours under ₹100" and book verified spaces instantly.',
  },
  {
    icon: IndianRupee,
    badge: 'Earn Passive Income',
    title: 'List your idle parking space in 60 seconds',
    body: 'Set hourly rates, choose available hours, manage bookings, and keep 88% of every booking.',
  },
];

export default function OnboardingPage() {
  const [step, setStep] = useState(0);
  const navigate = useNavigate();
  const slide = SLIDES[step];
  const Icon = slide.icon;

  function finish() {
    localStorage.setItem('slotza_onboarded', '1');
    navigate('/login');
  }

  return (
    <div className="mobile-shell bg-white px-6 py-8 justify-between safe-top safe-bottom">
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-2">
          <div className="w-8 h-8 rounded-xl bg-emerald-600 text-white font-black flex items-center justify-center">S</div>
          <span className="font-extrabold text-slate-900">Slotza</span>
        </div>
        <button onClick={finish} className="text-xs font-semibold text-slate-500 hover:text-slate-800">
          Skip
        </button>
      </div>

      <div className="my-auto py-8 text-center">
        <div className="w-24 h-24 rounded-3xl bg-emerald-50 border border-emerald-100 text-emerald-600 flex items-center justify-center mx-auto mb-6 shadow-sm">
          <Icon className="w-12 h-12" />
        </div>
        <span className="inline-block px-3 py-1 rounded-full bg-emerald-100 text-emerald-800 text-xs font-bold mb-3">
          {slide.badge}
        </span>
        <h2 className="text-2xl font-extrabold text-slate-900 leading-snug">{slide.title}</h2>
        <p className="text-sm text-slate-600 mt-3 leading-relaxed">{slide.body}</p>
      </div>

      <div>
        <div className="flex items-center justify-center gap-2 mb-6">
          {SLIDES.map((_, idx) => (
            <button
              key={idx}
              onClick={() => setStep(idx)}
              className={`h-2 rounded-full transition-all ${
                idx === step ? 'w-7 bg-emerald-600' : 'w-2 bg-slate-200'
              }`}
              aria-label={`Slide ${idx + 1}`}
            />
          ))}
        </div>

        <button
          onClick={() => (step < SLIDES.length - 1 ? setStep(step + 1) : finish())}
          className="w-full py-3.5 rounded-2xl bg-emerald-600 hover:bg-emerald-700 text-white font-bold text-sm flex items-center justify-center gap-2 shadow-md shadow-emerald-600/20 active:scale-[0.98] transition"
        >
          {step < SLIDES.length - 1 ? 'Continue' : 'Get Started'}
          <ArrowRight className="w-4 h-4" />
        </button>
      </div>
    </div>
  );
}
