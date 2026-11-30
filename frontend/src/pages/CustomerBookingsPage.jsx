import React, { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Calendar, Clock, MapPin } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import StatusBadge from '../components/StatusBadge';
import { EmptyState, ErrorState, LoadingState } from '../components/StateViews';
import { apiRequest } from '../services/api';

export default function CustomerBookingsPage() {
  const [bookings, setBookings] = useState([]);
  const [tab, setTab] = useState('upcoming');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [busyId, setBusyId] = useState(null);
  const navigate = useNavigate();

  async function loadBookings() {
    setLoading(true);
    setError('');
    try {
      const data = await apiRequest('/api/bookings/my');
      setBookings(data);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadBookings();
  }, []);

  async function handleCancel(bookingId) {
    setBusyId(bookingId);
    try {
      await apiRequest(`/api/bookings/${bookingId}/cancel`, { method: 'POST' });
      await loadBookings();
    } catch (err) {
      alert(err.message);
    } finally {
      setBusyId(null);
    }
  }

  const upcoming = bookings.filter((b) => ['pending', 'confirmed'].includes(b.status));
  const past = bookings.filter((b) => !['pending', 'confirmed'].includes(b.status));
  const list = tab === 'upcoming' ? upcoming : past;

  return (
    <MobileLayout title="My Bookings" subtitle="Upcoming & past reservations">
      <div className="grid grid-cols-2 gap-2 p-1 rounded-xl bg-slate-200/70 mb-4">
        <button
          onClick={() => setTab('upcoming')}
          className={`py-2 rounded-lg text-xs font-bold transition ${
            tab === 'upcoming' ? 'bg-white text-emerald-700 shadow-xs' : 'text-slate-600'
          }`}
        >
          Upcoming ({upcoming.length})
        </button>
        <button
          onClick={() => setTab('past')}
          className={`py-2 rounded-lg text-xs font-bold transition ${
            tab === 'past' ? 'bg-white text-emerald-700 shadow-xs' : 'text-slate-600'
          }`}
        >
          Previous ({past.length})
        </button>
      </div>

      {loading ? (
        <LoadingState message="Loading your bookings..." />
      ) : error ? (
        <ErrorState message={error} onRetry={loadBookings} />
      ) : list.length === 0 ? (
        <EmptyState
          title={`No ${tab} bookings`}
          subtitle="Search nearby parking spaces and reserve your slot in seconds."
          action={
            <button onClick={() => navigate('/search')} className="px-4 py-2 rounded-xl bg-emerald-600 text-white text-xs font-bold">
              Explore Parking
            </button>
          }
        />
      ) : (
        <div className="space-y-3">
          {list.map((b) => (
            <div key={b.id} className="p-4 rounded-2xl bg-white border border-slate-200 shadow-xs space-y-2.5">
              <div className="flex items-start justify-between gap-2">
                <div className="min-w-0">
                  <h3 className="text-sm font-extrabold text-slate-900 truncate">{b.listing_title}</h3>
                  <p className="text-xs text-slate-500 flex items-center gap-1 mt-0.5 truncate">
                    <MapPin className="w-3.5 h-3.5 text-emerald-600 shrink-0" />
                    {b.listing_address}
                  </p>
                </div>
                <StatusBadge status={b.status} />
              </div>

              <div className="flex items-center gap-4 text-xs text-slate-600">
                <span className="flex items-center gap-1">
                  <Calendar className="w-3.5 h-3.5 text-slate-400" />
                  {b.booking_date}
                </span>
                <span className="flex items-center gap-1">
                  <Clock className="w-3.5 h-3.5 text-slate-400" />
                  {b.start_time} – {b.end_time}
                </span>
              </div>

              <div className="flex items-center justify-between pt-2.5 border-t border-slate-100">
                <div>
                  <span className="text-sm font-extrabold text-emerald-700">₹{b.total_amount}</span>
                  <span className="text-[10px] text-slate-500 ml-1.5">(Simulated)</span>
                </div>
                <div className="flex gap-2">
                  <button
                    onClick={() => navigate(`/booking-confirmation/${b.id}`)}
                    className="px-3 py-1.5 rounded-xl bg-slate-100 text-slate-800 text-xs font-semibold"
                  >
                    Receipt
                  </button>
                  {['pending', 'confirmed'].includes(b.status) && (
                    <button
                      disabled={busyId === b.id}
                      onClick={() => handleCancel(b.id)}
                      className="px-3 py-1.5 rounded-xl bg-rose-50 text-rose-700 border border-rose-200 text-xs font-semibold"
                    >
                      {busyId === b.id ? 'Cancelling...' : 'Cancel'}
                    </button>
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
