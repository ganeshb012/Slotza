import React, { useEffect, useState } from 'react';
import { Calendar, Check, Clock, X } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import StatusBadge from '../components/StatusBadge';
import { EmptyState, ErrorState, LoadingState } from '../components/StateViews';
import { apiRequest } from '../services/api';

export default function OwnerBookingsPage() {
  const [bookings, setBookings] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  async function load() {
    setLoading(true);
    setError('');
    try {
      const data = await apiRequest('/api/owners/bookings');
      setBookings(data);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
  }, []);

  async function runAction(id, action) {
    try {
      await apiRequest(`/api/owners/bookings/${id}/action?action=${action}`, { method: 'POST' });
      await load();
    } catch (err) {
      alert(err.message);
    }
  }

  return (
    <MobileLayout title="Incoming Bookings" subtitle="Approve, complete, or manage slots">
      {loading ? (
        <LoadingState message="Loading owner bookings..." />
      ) : error ? (
        <ErrorState message={error} onRetry={load} />
      ) : bookings.length === 0 ? (
        <EmptyState title="No bookings yet" subtitle="Bookings made on your parking spaces will appear here." />
      ) : (
        <div className="space-y-3">
          {bookings.map((b) => (
            <div key={b.id} className="p-4 rounded-2xl bg-white border border-slate-200 shadow-xs space-y-2.5">
              <div className="flex items-start justify-between gap-2">
                <div className="min-w-0">
                  <h3 className="text-sm font-extrabold text-slate-900 truncate">{b.listing_title}</h3>
                  <div className="text-xs text-slate-600 mt-0.5">
                    Driver: <span className="font-semibold">{b.customer_name}</span> ({b.vehicle_number || 'No plate'})
                  </div>
                </div>
                <StatusBadge status={b.status} />
              </div>

              <div className="flex items-center gap-4 text-xs text-slate-500">
                <span className="flex items-center gap-1">
                  <Calendar className="w-3.5 h-3.5" /> {b.booking_date}
                </span>
                <span className="flex items-center gap-1">
                  <Clock className="w-3.5 h-3.5" /> {b.start_time} – {b.end_time}
                </span>
              </div>

              <div className="flex items-center justify-between pt-2 border-t border-slate-100">
                <div className="text-xs">
                  <span className="text-slate-500">Your Net: </span>
                  <span className="font-extrabold text-emerald-700">₹{b.owner_earnings}</span>
                  <span className="text-[10px] text-slate-400 ml-1">(of ₹{b.total_amount})</span>
                </div>

                <div className="flex gap-1.5">
                  {b.status === 'pending' && (
                    <button
                      onClick={() => runAction(b.id, 'accept')}
                      className="px-2.5 py-1 rounded-lg bg-emerald-600 text-white text-[11px] font-bold flex items-center gap-1"
                    >
                      <Check className="w-3 h-3" /> Accept
                    </button>
                  )}
                  {['pending', 'confirmed'].includes(b.status) && (
                    <>
                      <button
                        onClick={() => runAction(b.id, 'complete')}
                        className="px-2.5 py-1 rounded-lg bg-emerald-50 text-emerald-800 text-[11px] font-bold"
                      >
                        Mark Completed
                      </button>
                      <button
                        onClick={() => runAction(b.id, 'reject')}
                        className="px-2.5 py-1 rounded-lg bg-rose-50 text-rose-700 text-[11px] font-bold flex items-center gap-0.5"
                      >
                        <X className="w-3 h-3" /> Reject
                      </button>
                    </>
                  )}
                </div>
              </div>
            </div>
          ))}
        </div>
      )}
    </MobileLayout>
  );
}
