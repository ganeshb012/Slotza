import React from 'react';
import { useNavigate } from 'react-router-dom';
import { ArrowLeft, Settings, UserCircle2 } from 'lucide-react';
import { useAuth } from '../context/AuthContext';

export default function TopBar({ title, subtitle, showBack = false, rightSlot }) {
  const navigate = useNavigate();
  const { user } = useAuth();

  return (
    <header className="sticky top-0 z-30 bg-white/95 backdrop-blur-md border-b border-slate-200/80 safe-top px-4 pb-3">
      <div className="flex items-center justify-between gap-2">
        <div className="flex items-center gap-2.5 min-w-0">
          {showBack ? (
            <button
              onClick={() => navigate(-1)}
              className="w-9 h-9 rounded-xl bg-slate-100 hover:bg-slate-200 flex items-center justify-center text-slate-700 active:scale-95 transition shrink-0"
              aria-label="Go back"
            >
              <ArrowLeft className="w-5 h-5" />
            </button>
          ) : (
            <div className="w-9 h-9 rounded-xl bg-emerald-600 flex items-center justify-center text-white font-extrabold text-base shadow-sm shrink-0">
              S
            </div>
          )}
          <div className="min-w-0">
            <h1 className="text-base font-bold text-slate-900 truncate">{title}</h1>
            {subtitle && <p className="text-[11px] text-slate-500 truncate">{subtitle}</p>}
          </div>
        </div>

        <div className="flex items-center gap-1.5 shrink-0">
          {rightSlot}
          <button
            onClick={() => navigate('/settings')}
            className="w-9 h-9 rounded-xl bg-slate-100 flex items-center justify-center text-slate-600 active:scale-95 transition"
            aria-label="Settings"
          >
            <Settings className="w-4.5 h-4.5" />
          </button>
          {user && (
            <button
              onClick={() => navigate('/profile')}
              className="w-9 h-9 rounded-xl bg-emerald-50 border border-emerald-200 flex items-center justify-center text-emerald-700 active:scale-95 transition"
              aria-label="Profile"
            >
              <UserCircle2 className="w-5 h-5" />
            </button>
          )}
        </div>
      </div>
    </header>
  );
}
