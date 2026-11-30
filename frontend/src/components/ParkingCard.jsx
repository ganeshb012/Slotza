import React from 'react';
import { useNavigate } from 'react-router-dom';
import { Car, CheckCircle2, MapPin, Navigation, ShieldCheck } from 'lucide-react';
import { resolveAssetUrl } from '../services/api';
import { useAuth } from '../context/AuthContext';
import { t } from '../utils/i18n';

export default function ParkingCard({ listing, compact = false, onBookClick }) {
  const navigate = useNavigate();
  const { language } = useAuth();

  return (
    <div className="rounded-2xl bg-white border border-slate-200/80 shadow-sm overflow-hidden transition active:scale-[0.995]">
      <div className={`relative ${compact ? 'h-32' : 'h-40'} bg-emerald-900 overflow-hidden`}>
        <img
          src={resolveAssetUrl(listing.image_url)}
          alt={listing.title}
          className="w-full h-full object-cover"
          onError={(e) => {
            e.currentTarget.src = '/demo/phoenix-mall.svg';
          }}
        />
        <div className="absolute top-2.5 left-2.5 flex flex-wrap gap-1.5">
          {listing.is_demo && (
            <span className="px-2 py-0.5 rounded-full bg-slate-900/80 backdrop-blur text-white text-[10px] font-semibold">
              {t(language, 'sampleBadge')}
            </span>
          )}
          <span className="px-2 py-0.5 rounded-full bg-white/95 text-slate-800 text-[10px] font-semibold capitalize">
            {listing.parking_type}
          </span>
        </div>
        <div className="absolute top-2.5 right-2.5">
          <span
            className={`inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-[11px] font-bold shadow-xs ${
              listing.is_available_now
                ? 'bg-emerald-600 text-white'
                : 'bg-rose-600 text-white'
            }`}
          >
            <CheckCircle2 className="w-3 h-3" />
            {listing.is_available_now ? `${listing.available_slots ?? listing.total_slots} ${t(language, 'available')}` : t(language, 'full')}
          </span>
        </div>
      </div>

      <div className="p-3.5">
        <div className="flex items-start justify-between gap-2">
          <div className="min-w-0">
            <h3 className="text-sm font-bold text-slate-900 truncate">{listing.title}</h3>
            <p className="flex items-center gap-1 text-xs text-slate-500 mt-0.5 truncate">
              <MapPin className="w-3.5 h-3.5 text-emerald-600 shrink-0" />
              <span className="truncate">{listing.address}</span>
            </p>
          </div>
          <div className="text-right shrink-0">
            <div className="text-base font-extrabold text-emerald-700">₹{Math.round(listing.hourly_rate)}</div>
            <div className="text-[10px] text-slate-500 font-medium">{t(language, 'perHour')}</div>
          </div>
        </div>

        <div className="flex items-center justify-between mt-3 pt-2.5 border-t border-slate-100 gap-2">
          <div className="flex items-center gap-3 text-[11px] text-slate-600">
            {listing.distance_km !== null && listing.distance_km !== undefined && (
              <span className="inline-flex items-center gap-1 font-medium text-emerald-700">
                <Navigation className="w-3 h-3" />
                {listing.distance_km} km
              </span>
            )}
            <span className="inline-flex items-center gap-1">
              <Car className="w-3.5 h-3.5 text-slate-400" />
              {listing.vehicle_type === 'car_bike' ? 'Car & Bike' : listing.vehicle_type?.toUpperCase()}
            </span>
            <span className="inline-flex items-center gap-1">
              <ShieldCheck className="w-3.5 h-3.5 text-emerald-600" />
              Verified
            </span>
          </div>

          <div className="flex items-center gap-1.5">
            <button
              onClick={() => navigate(`/parking/${listing.id}`)}
              className="px-3 py-1.5 rounded-xl bg-slate-100 hover:bg-slate-200 text-slate-800 text-xs font-semibold transition active:scale-95"
            >
              {t(language, 'viewDetails')}
            </button>
            {onBookClick && (
              <button
                onClick={() => onBookClick(listing)}
                className="px-3 py-1.5 rounded-xl bg-emerald-600 hover:bg-emerald-700 text-white text-xs font-semibold transition active:scale-95"
              >
                {t(language, 'bookNow')}
              </button>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
