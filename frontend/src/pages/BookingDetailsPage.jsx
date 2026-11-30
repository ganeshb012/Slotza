import React, { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { Calendar, Clock, Info } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import { ErrorState, LoadingState } from '../components/StateViews';
import { useAuth } from '../context/AuthContext';
import { apiRequest } from '../services/api';

export default function BookingDetailsPage() {
  const { id } = useParams();
  const navigate = useNavigate();
  const { user } = useAuth();

  const [bookingDate, setBookingDate] = useState(new Date().toISOString().slice(0, 10));
  const [startTime, setStartTime] = useState('10:00');
  const [endTime, setEndTime] = useState('13:00');
  const [vehicleNumber, setVehicleNumber] = useState(user?.vehicle_number || '');
  const [notes, setNotes] = useState('');
  const [preview, setPreview] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  async function loadPreview() {
    setLoading(true);
    setError('');
    try {
      const data = await apiRequest('/api/bookings/preview', {
        method: 'POST',
        body: {
          listing_id: Number(id),
          booking_date: bookingDate,
          start_time: startTime,
          end_time: endTime,
        },
      });
      setPreview(data);
    } catch (err) {
      setError(err.message);
      setPreview(null);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    if (endTime > startTime) {
      loadPreview();
    } else {
      setError('End time must be after start time');
      setPreview(null);
    }
  }, [id, bookingDate, startTime, endTime]);

  function proceedToPayment(e) {
    e.preventDefault();
    if (!preview || !preview.is_available) return;
    navigate('/payment', {
      state: {
        listing_id: Number(id),
        booking_date: bookingDate,
        start_time: startTime,
        end_time: endTime,
        vehicle_number: vehicleNumber,
        notes,
        preview,
      },
    });
  }

  return (
    <MobileLayout title="Booking Details" subtitle="Select date & time slot" showBack>
      <form onSubmit={proceedToPayment} className="space-y-4">
        <div className="p-4 rounded-2xl bg-white border border-slate-200 space-y-3 shadow-xs">
          <div>
            <label className="flex items-center gap-1.5 text-xs font-bold text-slate-700 mb-1.5">
              <Calendar className="w-3.5 h-3.5 text-emerald-600" />
              Parking Date
            </label>
            <input
              type="date"
              required
              value={bookingDate}
              onChange={(e) => setBookingDate(e.target.value)}
              className="w-full px-3 py-2.5 rounded-xl border border-slate-200 text-sm"
            />
          </div>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="flex items-center gap-1.5 text-xs font-bold text-slate-700 mb-1.5">
                <Clock className="w-3.5 h-3.5 text-emerald-600" />
                Start Time
              </label>
              <input
                type="time"
                required
                value={startTime}
                onChange={(e) => setStartTime(e.target.value)}
                className="w-full px-3 py-2.5 rounded-xl border border-slate-200 text-sm"
              />
            </div>
            <div>
              <label className="flex items-center gap-1.5 text-xs font-bold text-slate-700 mb-1.5">
                <Clock className="w-3.5 h-3.5 text-emerald-600" />
                End Time
              </label>
              <input
                type="time"
                required
                value={endTime}
                onChange={(e) => setEndTime(e.target.value)}
                className="w-full px-3 py-2.5 rounded-xl border border-slate-200 text-sm"
              />
            </div>
          </div>

          <div>
            <label className="block text-xs font-bold text-slate-700 mb-1.5">Vehicle Number</label>
            <input
              type="text"
              value={vehicleNumber}
              onChange={(e) => setVehicleNumber(e.target.value.toUpperCase())}
              placeholder="MH12AB4567"
              className="w-full px-3 py-2.5 rounded-xl border border-slate-200 text-sm"
            />
          </div>

          <div>
            <label className="block text-xs font-bold text-slate-700 mb-1.5">Notes for Owner (Optional)</label>
            <input
              type="text"
              value={notes}
              onChange={(e) => setNotes(e.target.value)}
              placeholder="SUV / Need ground floor entry"
              className="w-full px-3 py-2.5 rounded-xl border border-slate-200 text-sm"
            />
          </div>
        </div>

        {loading ? (
          <LoadingState message="Calculating cost & checking overlap..." />
        ) : error ? (
          <ErrorState message={error} onRetry={loadPreview} />
        ) : preview ? (
          <div className="p-4 rounded-2xl bg-white border border-emerald-200 shadow-xs space-y-2.5">
            <div className="flex items-center justify-between">
              <h3 className="text-sm font-extrabold text-slate-900">{preview.listing_title}</h3>
              <span
                className={`px-2.5 py-0.5 rounded-full text-[11px] font-bold ${
                  preview.is_available ? 'bg-emerald-50 text-emerald-700' : 'bg-rose-50 text-rose-700'
                }`}
              >
                {preview.availability_message}
              </span>
            </div>

            <div className="text-xs space-y-1.5 pt-2 border-t border-slate-100 text-slate-600">
              <div className="flex justify-between">
                <span>Duration ({preview.duration_hours} hrs × ₹{preview.hourly_rate}/hr)</span>
                <span className="font-semibold text-slate-900">₹{preview.base_amount}</span>
              </div>
              <div className="flex justify-between text-[11px] text-slate-500">
                <span>Includes Slotza Platform Fee ({Math.round(preview.commission_rate * 100)}%)</span>
                <span>₹{preview.commission_amount}</span>
              </div>
              <div className="flex justify-between text-[11px] text-slate-500">
                <span>Owner Payout</span>
                <span>₹{preview.owner_earnings}</span>
              </div>
              <div className="flex justify-between pt-2 border-t border-slate-100 text-sm font-extrabold text-slate-900">
                <span>Final Payable Amount</span>
                <span className="text-emerald-700">₹{preview.total_amount}</span>
              </div>
            </div>

            <div className="flex items-start gap-2 p-2.5 rounded-xl bg-slate-50 text-[11px] text-slate-600">
              <Info className="w-4 h-4 text-emerald-600 shrink-0 mt-0.5" />
              <span>Slotza prevents overlapping bookings automatically using atomic slot locks.</span>
            </div>
          </div>
        ) : null}

        <button
          type="submit"
          disabled={!preview || !preview.is_available || loading}
          className="w-full py-3.5 rounded-2xl bg-emerald-600 hover:bg-emerald-700 disabled:opacity-50 text-white font-extrabold text-sm shadow-md active:scale-[0.98] transition"
        >
          Continue to Simulated Payment
        </button>
      </form>
    </MobileLayout>
  );
}
