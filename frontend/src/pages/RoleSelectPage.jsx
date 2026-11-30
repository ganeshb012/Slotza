import React from 'react';
import { useNavigate } from 'react-router-dom';
import { Building2, Car, ChevronRight } from 'lucide-react';

export default function RoleSelectPage() {
  const navigate = useNavigate();

  return (
    <div className="mobile-shell bg-slate-50 px-5 py-8 justify-between safe-top safe-bottom">
      <div>
        <div className="flex items-center gap-2 mb-8">
          <div className="w-9 h-9 rounded-xl bg-emerald-600 text-white font-black flex items-center justify-center">S</div>
          <span className="font-extrabold text-lg text-slate-900">Slotza</span>
        </div>
        <h1 className="text-2xl font-extrabold text-slate-900">How will you use Slotza?</h1>
        <p className="text-sm text-slate-500 mt-1.5">Choose your primary role to personalize your mobile experience.</p>

        <div className="space-y-4 mt-7">
          <button
            onClick={() => navigate('/register?role=customer')}
            className="w-full text-left p-5 rounded-2xl bg-white border-2 border-emerald-100 hover:border-emerald-500 shadow-sm flex items-center gap-4 active:scale-[0.99] transition"
          >
            <div className="w-14 h-14 rounded-2xl bg-emerald-50 text-emerald-600 flex items-center justify-center shrink-0">
              <Car className="w-7 h-7" />
            </div>
            <div className="flex-1">
              <h2 className="text-base font-bold text-slate-900">I need Parking (Customer)</h2>
              <p className="text-xs text-slate-500 mt-1">Search nearby spots, compare hourly prices, and book via tap or voice AI.</p>
            </div>
            <ChevronRight className="w-5 h-5 text-slate-400" />
          </button>

          <button
            onClick={() => navigate('/register?role=owner')}
            className="w-full text-left p-5 rounded-2xl bg-white border-2 border-slate-200 hover:border-emerald-500 shadow-sm flex items-center gap-4 active:scale-[0.99] transition"
          >
            <div className="w-14 h-14 rounded-2xl bg-teal-50 text-teal-700 flex items-center justify-center shrink-0">
              <Building2 className="w-7 h-7" />
            </div>
            <div className="flex-1">
              <h2 className="text-base font-bold text-slate-900">I have Parking (Owner)</h2>
              <p className="text-xs text-slate-500 mt-1">List residential or commercial slots, accept bookings, and earn 88% per booking.</p>
            </div>
            <ChevronRight className="w-5 h-5 text-slate-400" />
          </button>
        </div>
      </div>

      <div className="text-center pt-6">
        <p className="text-xs text-slate-500">Already have an account?</p>
        <button
          onClick={() => navigate('/login')}
          className="mt-1.5 text-sm font-bold text-emerald-700 hover:underline"
        >
          Sign in to Slotza
        </button>
      </div>
    </div>
  );
}
