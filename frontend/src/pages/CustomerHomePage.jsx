import React, { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { MapPin, Mic, Search, SlidersHorizontal, Sparkles } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import ParkingCard from '../components/ParkingCard';
import { EmptyState, ErrorState, LoadingState } from '../components/StateViews';
import { useAuth } from '../context/AuthContext';
import { apiRequest } from '../services/api';
import { t } from '../utils/i18n';

const QUICK_SPOTS = ['Phoenix Mall', 'Hospital', 'Railway Station', 'Koregaon Park'];

export default function CustomerHomePage() {
  const { user, language } = useAuth();
  const navigate = useNavigate();
  const [listings, setListings] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [quickQuery, setQuickQuery] = useState('');

  async function loadNearby(lat = 18.5204, lng = 73.8567) {
    setLoading(true);
    setError('');
    try {
      const data = await apiRequest(`/api/parking/search?lat=${lat}&lng=${lng}`);
      setListings(data);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadNearby();
  }, []);

  function handleSearchSubmit(e) {
    e.preventDefault();
    navigate(`/search?q=${encodeURIComponent(quickQuery)}`);
  }

  return (
    <MobileLayout title="Slotza" subtitle={t(language, 'appTagline')}>
      <div className="space-y-4">
        <div className="rounded-2xl bg-gradient-to-br from-emerald-700 to-emerald-600 text-white p-4 shadow-md">
          <p className="text-xs text-emerald-100 font-medium">
            Hello, {user?.name?.split(' ')[0] || 'Driver'} 👋
          </p>
          <h2 className="text-lg font-extrabold mt-0.5 leading-snug">
            {t(language, 'findParking')} near your destination
          </h2>

          <form onSubmit={handleSearchSubmit} className="mt-3 flex gap-2">
            <div className="relative flex-1">
              <Search className="w-4 h-4 text-slate-400 absolute left-3 top-3" />
              <input
                type="text"
                value={quickQuery}
                onChange={(e) => setQuickQuery(e.target.value)}
                placeholder={t(language, 'searchPlaceholder')}
                className="w-full pl-9 pr-3 py-2.5 rounded-xl bg-white text-slate-900 text-xs font-medium placeholder:text-slate-400 focus:outline-none"
              />
            </div>
            <button
              type="button"
              onClick={() => navigate('/search')}
              className="px-3 rounded-xl bg-white/15 hover:bg-white/25 text-white flex items-center justify-center"
              aria-label="Filters"
            >
              <SlidersHorizontal className="w-4 h-4" />
            </button>
          </form>

          <div className="flex gap-1.5 overflow-x-auto pt-3 pb-0.5 no-scrollbar">
            {QUICK_SPOTS.map((spot) => (
              <button
                key={spot}
                onClick={() => navigate(`/search?location=${encodeURIComponent(spot)}`)}
                className="px-3 py-1 rounded-full bg-white/15 hover:bg-white/25 text-[11px] font-semibold whitespace-nowrap transition"
              >
                <MapPin className="w-3 h-3 inline mr-1 -mt-0.5" />
                {spot}
              </button>
            ))}
          </div>
        </div>

        <button
          onClick={() => navigate('/assistant')}
          className="w-full p-3.5 rounded-2xl bg-white border border-emerald-200 shadow-xs flex items-center gap-3 text-left active:scale-[0.99] transition"
        >
          <div className="w-11 h-11 rounded-2xl bg-emerald-50 text-emerald-600 flex items-center justify-center shrink-0">
            <Mic className="w-5 h-5" />
          </div>
          <div className="flex-1 min-w-0">
            <div className="flex items-center gap-1.5 text-xs font-extrabold text-emerald-800">
              <Sparkles className="w-3.5 h-3.5" />
              Ask Slotza Voice &amp; Text AI
            </div>
            <p className="text-[11px] text-slate-500 truncate mt-0.5">
              “Find parking near Phoenix Mall for 3 hours under ₹100”
            </p>
          </div>
        </button>

        <div>
          <div className="flex items-center justify-between mb-2.5">
            <h3 className="text-sm font-extrabold text-slate-900">{t(language, 'nearbySpaces')}</h3>
            <button
              onClick={() => navigate('/map')}
              className="text-xs font-bold text-emerald-700 hover:underline"
            >
              Open Map
            </button>
          </div>

          {loading ? (
            <LoadingState message="Finding nearby parking..." />
          ) : error ? (
            <ErrorState message={error} onRetry={() => loadNearby()} />
          ) : listings.length === 0 ? (
            <EmptyState title="No parking spaces found" subtitle="Try searching another area." />
          ) : (
            <div className="space-y-3.5">
              {listings.map((item) => (
                <ParkingCard
                  key={item.id}
                  listing={item}
                  onBookClick={(l) => navigate(`/book/${l.id}`)}
                />
              ))}
            </div>
          )}
        </div>
      </div>
    </MobileLayout>
  );
}
