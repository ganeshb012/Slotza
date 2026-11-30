import React, { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Building2, CalendarCheck, IndianRupee, Mic, Plus, Sparkles } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import { ErrorState, LoadingState } from '../components/StateViews';
import StatusBadge from '../components/StatusBadge';
import { useAuth } from '../context/AuthContext';
import { apiRequest } from '../services/api';

export default function OwnerDashboardPage() {
  const { user } = useAuth();
  const navigate = useNavigate();
  const [earnings, setEarnings] = useState(null);
  const [listings, setListings] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  async function loadOwnerData() {
    setLoading(true);
    setError('');
    try {
      const [e, l] = await Promise.all([
        apiRequest('/api/owners/earnings'),
        apiRequest('/api/owners/listings'),
      ]);
      setEarnings(e);
      setListings(l);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadOwnerData();
  }, []);

  return (
    <MobileLayout title="Owner Studio" subtitle={`Host: ${user?.name || 'Partner'}`}>
      {loading ? (
        <LoadingState message="Loading owner dashboard..." />
      ) : error ? (
        <ErrorState message={error} onRetry={loadOwnerData} />
      ) : (
        <div className="space-y-4">
          <div className="rounded-2xl bg-gradient-to-br from-emerald-700 to-teal-600 text-white p-4 shadow-md">
            <div className="text-xs text-emerald-100 font-medium">Total Net Earnings (88% Share)</div>
            <div className="text-3xl font-black mt-1">₹{earnings?.total_net_earnings ?? 0}</div>
            <div className="text-[11px] text-emerald-100 mt-1">
              This week: ₹{earnings?.this_week_earnings ?? 0} • Platform fee: {Math.round((earnings?.commission_rate ?? 0.12) * 100)}%
            </div>
            <div className="grid grid-cols-2 gap-2 mt-4">
              <button
                onClick={() => navigate('/owner/add')}
                className="py-2.5 rounded-xl bg-white text-emerald-800 text-xs font-extrabold flex items-center justify-center gap-1.5 shadow-xs active:scale-95 transition"
              >
                <Plus className="w-4 h-4" />
                Add Parking Space
              </button>
              <button
                onClick={() => navigate('/assistant')}
                className="py-2.5 rounded-xl bg-white/15 hover:bg-white/25 text-white text-xs font-bold flex items-center justify-center gap-1.5"
              >
                <Mic className="w-4 h-4" />
                Voice List / AI
              </button>
            </div>
          </div>

          <div className="grid grid-cols-3 gap-2.5">
            <button
              onClick={() => navigate('/owner/listings')}
              className="p-3 rounded-2xl bg-white border border-slate-200 text-left shadow-xs"
            >
              <Building2 className="w-5 h-5 text-emerald-600 mb-1.5" />
              <div className="text-lg font-black text-slate-900">{listings.length}</div>
              <div className="text-[11px] text-slate-500 font-medium">Spaces</div>
            </button>
            <button
              onClick={() => navigate('/owner/bookings')}
              className="p-3 rounded-2xl bg-white border border-slate-200 text-left shadow-xs"
            >
              <CalendarCheck className="w-5 h-5 text-emerald-600 mb-1.5" />
              <div className="text-lg font-black text-slate-900">
                {(earnings?.confirmed_bookings_count ?? 0) + (earnings?.pending_bookings_count ?? 0)}
              </div>
              <div className="text-[11px] text-slate-500 font-medium">Active Bookings</div>
            </button>
            <button
              onClick={() => navigate('/owner/earnings')}
              className="p-3 rounded-2xl bg-white border border-slate-200 text-left shadow-xs"
            >
              <IndianRupee className="w-5 h-5 text-emerald-600 mb-1.5" />
              <div className="text-lg font-black text-slate-900">{earnings?.completed_bookings_count ?? 0}</div>
              <div className="text-[11px] text-slate-500 font-medium">Completed</div>
            </button>
          </div>

          <div className="p-3.5 rounded-2xl bg-emerald-50 border border-emerald-200 flex items-center gap-3">
            <Sparkles className="w-5 h-5 text-emerald-700 shrink-0" />
            <div className="text-xs text-emerald-950">
              Try saying in Slotza AI: <span className="font-bold">“How much did I earn this week?”</span>
            </div>
          </div>

          <div>
            <div className="flex items-center justify-between mb-2">
              <h3 className="text-sm font-extrabold text-slate-900">Recent Bookings</h3>
              <button onClick={() => navigate('/owner/bookings')} className="text-xs font-bold text-emerald-700">
                View All
              </button>
            </div>
            <div className="space-y-2.5">
              {(earnings?.recent_transactions || []).slice(0, 4).map((b) => (
                <div key={b.id} className="p-3.5 rounded-2xl bg-white border border-slate-200 flex items-center justify-between gap-2 shadow-xs">
                  <div className="min-w-0">
                    <div className="text-xs font-bold text-slate-900 truncate">{b.listing_title}</div>
                    <div className="text-[11px] text-slate-500">
                      {b.customer_name} • {b.booking_date} ({b.start_time}–{b.end_time})
                    </div>
                  </div>
                  <div className="text-right shrink-0">
                    <div className="text-xs font-extrabold text-emerald-700">+₹{b.owner_earnings}</div>
                    <StatusBadge status={b.status} />
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>
      )}
    </MobileLayout>
  );
}
