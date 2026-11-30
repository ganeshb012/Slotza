import React, { useState } from 'react';
import { useLocation, useNavigate } from 'react-router-dom';
import { AlertTriangle, CreditCard, ShieldCheck, Smartphone, Wallet } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import { EmptyState } from '../components/StateViews';
import { apiRequest } from '../services/api';
import { useAuth } from '../context/AuthContext';
import { t } from '../utils/i18n';

const METHODS = [
  { id: 'upi_sim', label: 'UPI (Simulated)', desc: 'GPay / PhonePe / Paytm test flow', icon: Smartphone },
  { id: 'card_sim', label: 'Card (Simulated)', desc: 'Visa / Mastercard demo mode', icon: CreditCard },
  { id: 'wallet_sim', label: 'Slotza Wallet (Simulated)', desc: 'Instant prototype credit', icon: Wallet },
];

export default function PaymentSimulationPage() {
  const { state } = useLocation();
  const navigate = useNavigate();
  const { language } = useAuth();
  const [method, setMethod] = useState('upi_sim');
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState('');

  if (!state?.preview) {
    return (
      <MobileLayout title="Simulated Payment" showBack>
        <EmptyState
          title="No booking selected"
          subtitle="Choose a parking space and time slot first."
          action={
            <button onClick={() => navigate('/search')} className="px-4 py-2 rounded-xl bg-emerald-600 text-white text-xs font-bold">
              Find Parking
            </button>
          }
        />
      </MobileLayout>
    );
  }

  async function confirmSimulatedPayment() {
    setSubmitting(true);
    setError('');
    try {
      const booking = await apiRequest('/api/bookings', {
        method: 'POST',
        body: {
          listing_id: state.listing_id,
          booking_date: state.booking_date,
          start_time: state.start_time,
          end_time: state.end_time,
          vehicle_number: state.vehicle_number,
          notes: state.notes,
          payment_method: method,
        },
      });
      navigate(`/booking-confirmation/${booking.id}`, { replace: true });
    } catch (err) {
      setError(err.message);
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <MobileLayout title="Payment Simulation" subtitle="Prototype Demo Mode" showBack>
      <div className="space-y-4">
        <div className="p-3.5 rounded-2xl bg-amber-50 border border-amber-200 flex items-start gap-2.5 text-amber-900">
          <AlertTriangle className="w-5 h-5 text-amber-600 shrink-0 mt-0.5" />
          <div className="text-xs leading-relaxed">
            <div className="font-extrabold">SIMULATED PROTOTYPE PAYMENT</div>
            <div>{t(language, 'simulatedNotice')}.</div>
          </div>
        </div>

        <div className="p-4 rounded-2xl bg-white border border-slate-200 shadow-xs">
          <div className="text-xs text-slate-500">Booking Summary</div>
          <div className="text-sm font-extrabold text-slate-900 mt-0.5">{state.preview.listing_title}</div>
          <div className="text-xs text-slate-600 mt-1">
            {state.booking_date} • {state.start_time} – {state.end_time} ({state.preview.duration_hours} hrs)
          </div>
          <div className="mt-3 pt-3 border-t border-slate-100 flex items-center justify-between">
            <span className="text-xs font-semibold text-slate-600">Payable Amount (Simulated)</span>
            <span className="text-xl font-black text-emerald-700">₹{state.preview.total_amount}</span>
          </div>
        </div>

        <div className="space-y-2.5">
          <h3 className="text-xs font-extrabold text-slate-700 uppercase tracking-wide">Choose Simulation Method</h3>
          {METHODS.map((m) => {
            const Icon = m.icon;
            const active = method === m.id;
            return (
              <button
                key={m.id}
                type="button"
                onClick={() => setMethod(m.id)}
                className={`w-full p-3.5 rounded-2xl border-2 text-left flex items-center gap-3 transition ${
                  active ? 'bg-emerald-50/70 border-emerald-600' : 'bg-white border-slate-200'
                }`}
              >
                <div className={`w-10 h-10 rounded-xl flex items-center justify-center ${active ? 'bg-emerald-600 text-white' : 'bg-slate-100 text-slate-600'}`}>
                  <Icon className="w-5 h-5" />
                </div>
                <div className="flex-1">
                  <div className="text-sm font-bold text-slate-900">{m.label}</div>
                  <div className="text-[11px] text-slate-500">{m.desc}</div>
                </div>
              </button>
            );
          })}
        </div>

        {error && (
          <div className="p-3 rounded-xl bg-rose-50 border border-rose-200 text-xs font-medium text-rose-800">
            {error}
          </div>
        )}

        <button
          onClick={confirmSimulatedPayment}
          disabled={submitting}
          className="w-full py-3.5 rounded-2xl bg-emerald-600 hover:bg-emerald-700 disabled:opacity-60 text-white font-extrabold text-sm flex items-center justify-center gap-2 shadow-md active:scale-[0.98] transition"
        >
          <ShieldCheck className="w-4 h-4" />
          {submitting ? 'Confirming Simulated Payment...' : `Complete Simulated Pay ₹${state.preview.total_amount}`}
        </button>
      </div>
    </MobileLayout>
  );
}
