import React, { useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { CarFront, Sparkles } from 'lucide-react';
import { useAuth } from '../context/AuthContext';

export default function SplashPage() {
  const navigate = useNavigate();
  const { isAuthenticated, user, loading } = useAuth();

  useEffect(() => {
    if (loading) return;
    const timer = setTimeout(() => {
      if (isAuthenticated && user) {
        navigate(user.role === 'owner' ? '/owner' : '/home', { replace: true });
      } else {
        const onboarded = localStorage.getItem('slotza_onboarded');
        navigate(onboarded ? '/login' : '/onboarding', { replace: true });
      }
    }, 950);
    return () => clearTimeout(timer);
  }, [loading, isAuthenticated, user, navigate]);

  return (
    <div className="mobile-shell bg-gradient-to-br from-emerald-700 via-emerald-600 to-teal-600 text-white items-center justify-center px-6 text-center">
      <div className="w-20 h-20 rounded-3xl bg-white/15 backdrop-blur-md border border-white/25 flex items-center justify-center shadow-xl mb-5">
        <CarFront className="w-11 h-11 text-white" />
      </div>
      <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-white/15 text-xs font-semibold mb-3">
        <Sparkles className="w-3.5 h-3.5" />
        AI-Powered Parking Marketplace
      </div>
      <h1 className="text-4xl font-black tracking-tight">Slotza</h1>
      <p className="text-emerald-50 text-sm mt-2 max-w-[260px]">
        Find verified residential &amp; commercial parking in seconds — by voice or tap.
      </p>
      <div className="mt-10 flex items-center gap-2 text-xs text-emerald-100">
        <span className="w-2 h-2 rounded-full bg-white animate-bounce" />
        <span className="w-2 h-2 rounded-full bg-white animate-bounce [animation-delay:150ms]" />
        <span className="w-2 h-2 rounded-full bg-white animate-bounce [animation-delay:300ms]" />
      </div>
    </div>
  );
}
