import React, { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { CalendarCheck2, CheckCircle2, MapPin, Receipt } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import { ErrorState, LoadingState } from '../components/StateViews';
import { apiRequest } from '../services/api';

export default function BookingConfirmationPage() {
  const { bookingId } = useParams();
  const navigate = useNavigate();
  const [booking, setBooking] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  useEffect(() => {
    apiRequest(`/api/bookings/${bookingId}`)
      .then(setBooking)
      .catch((err) => setError(err.message))
      .finally(() => setLoading(false));
  }, [bookingId]);

  return (
    <MobileLayout title="Booking Confirmed" hideBottomNav>
      {loading ? (
        <LoadingState message="Loading booking receipt..." />
      ) : error ? (
        <ErrorState message={error} />
      ) : booking ? (
        <div className="space-y-4 py-2">
          <div className="text-center py-4">
            <div className="w-16 h-16 rounded-full bg-emerald-100 text-emerald-600 flex items-center justify-center mx-auto mb-3">
              <CheckCircle2 className="w-10 h-10" />
            </div>
            <h2 className="text-xl font-black text-slate-900">Parking Reserved!</h2>
            <p className="text-xs text-slate-500 mt-1">Booking ID #{booking.id} • Status: {booking.status}</p>
          </div>

          <div className="p-4 rounded-2xl bg-white border border-slate-200 shadow-sm space-y-3">
            <div>
              <div className="text-sm font-extrabold text-slate-900">{booking.listing_title}</div>
              <div className="text-xs text-slate-500 flex items-center gap-1 mt-0.5">
                <MapPin className="w-3.5 h-3.5 text-emerald-600" />
                {booking.listing_address}
              </div>
            </div>

            <div className="grid grid-cols-2 gap-2 p-3 rounded-xl bg-slate-50 text-xs">
              <div>
                <div className="text-slate-500">Date</div>
                <div className="font-bold text-slate-900">{booking.booking_date}</div>
              </div>
              <div>
                <div className="text-slate-500">Time Window</div>
                <div className="font-bold text-slate-900">{booking.start_time} – {booking.end_time}</div>
              </div>
              <div>
                <div className="text-slate-500">Duration</div>
                <div className="font-bold text-slate-900">{booking.duration_hours} hr(s)</div>
              </div>
              <div>
                <div className="text-slate-500">Vehicle</div>
                <div className="font-bold text-slate-900">{booking.vehicle_number || 'N/A'}</div>
              </div>
            </div>

            {booking.payment && (
              <div className="pt-2 border-t border-slate-100 space-y-1 text-xs">
                <div className="flex items-center gap-1.5 font-bold text-amber-800 bg-amber-50 px-2.5 py-1.5 rounded-lg">
                  <Receipt className="w-3.5 h-3.5" />
                  {booking.payment.simulation_notice}
                </div>
                <div className="flex justify-between pt-2 text-slate-600">
                  <span>Transaction Ref</span>
                  <span className="font-mono font-semibold text-slate-800">{booking.payment.transaction_ref}</span>
                </div>
                <div className="flex justify-between text-slate-600">
                  <span>Total Paid (Simulated)</span>
                  <span className="font-extrabold text-emerald-700">₹{booking.total_amount}</span>
                </div>
              </div>
            )}
          </div>

          <div className="grid grid-cols-2 gap-2.5">
            <button
              onClick={() => navigate('/bookings')}
              className="py-3 rounded-xl bg-emerald-600 text-white text-xs font-bold flex items-center justify-center gap-1.5"
            >
              <CalendarCheck2 className="w-4 h-4" />
              My Bookings
            </button>
            <button
              onClick={() => navigate('/home')}
              className="py-3 rounded-xl bg-white border border-slate-200 text-slate-800 text-xs font-bold"
            >
              Back to Home
            </button>
          </div>
        </div>
      ) : null}
    </MobileLayout>
  );
}
