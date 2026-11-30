import React, { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { Car, CheckCircle2, Clock, MapPin, ShieldCheck, UserCheck } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import { ErrorState, LoadingState } from '../components/StateViews';
import { apiRequest, resolveAssetUrl } from '../services/api';

export default function ParkingDetailsPage() {
  const { id } = useParams();
  const navigate = useNavigate();
  const [listing, setListing] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  async function fetchDetails() {
    setLoading(true);
    setError('');
    try {
      const data = await apiRequest(`/api/parking/${id}`);
      setListing(data);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    fetchDetails();
  }, [id]);

  return (
    <MobileLayout title="Parking Details" showBack>
      {loading ? (
        <LoadingState message="Loading space details..." />
      ) : error ? (
        <ErrorState message={error} onRetry={fetchDetails} />
      ) : listing ? (
        <div className="space-y-4">
          <div className="rounded-2xl overflow-hidden bg-white border border-slate-200 shadow-xs">
            <div className="relative h-48 bg-emerald-900">
              <img
                src={resolveAssetUrl(listing.image_url)}
                alt={listing.title}
                className="w-full h-full object-cover"
              />
              {listing.is_demo && (
                <span className="absolute top-3 left-3 px-2.5 py-1 rounded-full bg-slate-900/80 text-white text-[10px] font-bold">
                  Sample Demo Data
                </span>
              )}
              <span className="absolute bottom-3 right-3 px-3 py-1 rounded-full bg-emerald-600 text-white text-sm font-extrabold shadow">
                ₹{Math.round(listing.hourly_rate)}/hr
              </span>
            </div>

            <div className="p-4">
              <div className="flex items-start justify-between gap-2">
                <h2 className="text-lg font-extrabold text-slate-900 leading-snug">{listing.title}</h2>
                <span className="px-2.5 py-0.5 rounded-full bg-emerald-50 text-emerald-700 text-[11px] font-bold capitalize shrink-0">
                  {listing.parking_type}
                </span>
              </div>
              <p className="flex items-start gap-1.5 text-xs text-slate-600 mt-1.5">
                <MapPin className="w-4 h-4 text-emerald-600 shrink-0 mt-0.5" />
                <span>{listing.address}, {listing.city}</span>
              </p>

              <p className="text-xs text-slate-600 mt-3 leading-relaxed">{listing.description}</p>

              <div className="grid grid-cols-3 gap-2 mt-4 pt-3 border-t border-slate-100 text-center">
                <div className="p-2 rounded-xl bg-slate-50">
                  <Car className="w-4 h-4 text-emerald-600 mx-auto mb-1" />
                  <div className="text-[11px] font-bold text-slate-800">{listing.total_slots} Total Slots</div>
                </div>
                <div className="p-2 rounded-xl bg-slate-50">
                  <CheckCircle2 className="w-4 h-4 text-emerald-600 mx-auto mb-1" />
                  <div className="text-[11px] font-bold text-slate-800">{listing.available_slots} Open Now</div>
                </div>
                <div className="p-2 rounded-xl bg-slate-50">
                  <UserCheck className="w-4 h-4 text-emerald-600 mx-auto mb-1" />
                  <div className="text-[11px] font-bold text-slate-800 truncate">{listing.owner_name}</div>
                </div>
              </div>
            </div>
          </div>

          <div className="p-4 rounded-2xl bg-white border border-slate-200 shadow-xs">
            <h3 className="text-xs font-extrabold text-slate-900 uppercase tracking-wide mb-2.5">Amenities &amp; Security</h3>
            <div className="flex flex-wrap gap-2">
              {(listing.amenities || []).map((am) => (
                <span
                  key={am}
                  className="inline-flex items-center gap-1 px-3 py-1 rounded-full bg-emerald-50 text-emerald-800 text-xs font-semibold"
                >
                  <ShieldCheck className="w-3.5 h-3.5" />
                  {am}
                </span>
              ))}
            </div>
          </div>

          <div className="p-4 rounded-2xl bg-white border border-slate-200 shadow-xs">
            <h3 className="text-xs font-extrabold text-slate-900 uppercase tracking-wide mb-2">Available Hours</h3>
            {listing.availability_slots?.length ? (
              <div className="space-y-1.5">
                {listing.availability_slots.map((slot, i) => (
                  <div key={i} className="flex items-center justify-between text-xs text-slate-700 bg-slate-50 px-3 py-2 rounded-xl">
                    <span className="flex items-center gap-1.5 font-semibold">
                      <Clock className="w-3.5 h-3.5 text-emerald-600" />
                      {slot.available_date || (slot.day_of_week === 'all' ? 'Daily' : slot.day_of_week)}
                    </span>
                    <span className="font-bold">{slot.start_time} – {slot.end_time}</span>
                  </div>
                ))}
              </div>
            ) : (
              <p className="text-xs text-slate-500">Open daily 06:00 – 23:00</p>
            )}
          </div>

          <div className="p-3 rounded-2xl bg-emerald-50 border border-emerald-200 text-[11px] text-emerald-900">
            Coordinates: {listing.latitude.toFixed(4)}, {listing.longitude.toFixed(4)} •{' '}
            <button onClick={() => navigate('/map')} className="font-bold underline">
              View on OpenStreetMap
            </button>
          </div>

          <button
            onClick={() => navigate(`/book/${listing.id}`)}
            className="w-full py-3.5 rounded-2xl bg-emerald-600 hover:bg-emerald-700 text-white font-extrabold text-sm shadow-md shadow-emerald-600/20 active:scale-[0.98] transition"
          >
            Select Date &amp; Book (₹{Math.round(listing.hourly_rate)}/hr)
          </button>
        </div>
      ) : null}
    </MobileLayout>
  );
}
