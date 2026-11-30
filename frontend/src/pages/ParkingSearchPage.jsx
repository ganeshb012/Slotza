import React, { useEffect, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { Search, SlidersHorizontal } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import ParkingCard from '../components/ParkingCard';
import { EmptyState, ErrorState, LoadingState } from '../components/StateViews';
import { apiRequest } from '../services/api';

export default function ParkingSearchPage() {
  const [searchParams] = useSearchParams();
  const navigate = useNavigate();

  const [filters, setFilters] = useState({
    location: searchParams.get('location') || searchParams.get('q') || '',
    booking_date: new Date().toISOString().slice(0, 10),
    start_time: '10:00',
    end_time: '13:00',
    max_budget: '',
    parking_type: 'all',
    max_distance_km: '',
    only_available: true,
    sort_by: 'recommended',
  });
  const [showFilters, setShowFilters] = useState(false);
  const [results, setResults] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  async function runSearch(active = filters) {
    setLoading(true);
    setError('');
    try {
      const params = new URLSearchParams();
      if (active.location.trim()) params.set('location', active.location.trim());
      if (active.booking_date) params.set('booking_date', active.booking_date);
      if (active.start_time && active.end_time && active.end_time > active.start_time) {
        params.set('start_time', active.start_time);
        params.set('end_time', active.end_time);
        const [sh, sm] = active.start_time.split(':').map(Number);
        const [eh, em] = active.end_time.split(':').map(Number);
        const hrs = Math.max(0.5, (eh * 60 + em - (sh * 60 + sm)) / 60);
        params.set('duration_hours', hrs.toFixed(2));
      }
      if (active.max_budget) params.set('max_budget', active.max_budget);
      if (active.parking_type !== 'all') params.set('parking_type', active.parking_type);
      if (active.max_distance_km) params.set('max_distance_km', active.max_distance_km);
      if (active.only_available) params.set('only_available', 'true');
      params.set('sort_by', active.sort_by);
      params.set('lat', '18.5204');
      params.set('lng', '73.8567');

      const data = await apiRequest(`/api/parking/search?${params.toString()}`);
      setResults(data);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    runSearch(filters);
  }, []);

  function handleSubmit(e) {
    e.preventDefault();
    runSearch(filters);
  }

  return (
    <MobileLayout title="Search Parking" subtitle="Live availability & price filters" showBack>
      <form onSubmit={handleSubmit} className="space-y-3 mb-4">
        <div className="flex gap-2">
          <div className="relative flex-1">
            <Search className="w-4 h-4 text-slate-400 absolute left-3.5 top-3" />
            <input
              type="text"
              value={filters.location}
              onChange={(e) => setFilters({ ...filters, location: e.target.value })}
              placeholder="Location (Phoenix Mall, Hospital, Station...)"
              className="w-full pl-10 pr-3 py-2.5 rounded-xl bg-white border border-slate-200 text-sm focus:outline-none focus:ring-2 focus:ring-emerald-500"
            />
          </div>
          <button
            type="button"
            onClick={() => setShowFilters(!showFilters)}
            className={`px-3.5 rounded-xl border flex items-center justify-center transition ${
              showFilters ? 'bg-emerald-600 text-white border-emerald-600' : 'bg-white text-slate-700 border-slate-200'
            }`}
            aria-label="Toggle filters"
          >
            <SlidersHorizontal className="w-4 h-4" />
          </button>
        </div>

        {showFilters && (
          <div className="p-4 rounded-2xl bg-white border border-slate-200 space-y-3 shadow-xs">
            <div className="grid grid-cols-3 gap-2">
              <div>
                <label className="block text-[11px] font-semibold text-slate-600 mb-1">Date</label>
                <input
                  type="date"
                  value={filters.booking_date}
                  onChange={(e) => setFilters({ ...filters, booking_date: e.target.value })}
                  className="w-full px-2 py-2 rounded-lg border border-slate-200 text-xs"
                />
              </div>
              <div>
                <label className="block text-[11px] font-semibold text-slate-600 mb-1">Start</label>
                <input
                  type="time"
                  value={filters.start_time}
                  onChange={(e) => setFilters({ ...filters, start_time: e.target.value })}
                  className="w-full px-2 py-2 rounded-lg border border-slate-200 text-xs"
                />
              </div>
              <div>
                <label className="block text-[11px] font-semibold text-slate-600 mb-1">End</label>
                <input
                  type="time"
                  value={filters.end_time}
                  onChange={(e) => setFilters({ ...filters, end_time: e.target.value })}
                  className="w-full px-2 py-2 rounded-lg border border-slate-200 text-xs"
                />
              </div>
            </div>

            <div className="grid grid-cols-2 gap-2">
              <div>
                <label className="block text-[11px] font-semibold text-slate-600 mb-1">Max Total Budget (₹)</label>
                <input
                  type="number"
                  min="10"
                  placeholder="e.g. 100"
                  value={filters.max_budget}
                  onChange={(e) => setFilters({ ...filters, max_budget: e.target.value })}
                  className="w-full px-3 py-2 rounded-lg border border-slate-200 text-xs"
                />
              </div>
              <div>
                <label className="block text-[11px] font-semibold text-slate-600 mb-1">Max Distance (km)</label>
                <input
                  type="number"
                  min="1"
                  placeholder="e.g. 10"
                  value={filters.max_distance_km}
                  onChange={(e) => setFilters({ ...filters, max_distance_km: e.target.value })}
                  className="w-full px-3 py-2 rounded-lg border border-slate-200 text-xs"
                />
              </div>
            </div>

            <div className="grid grid-cols-2 gap-2">
              <div>
                <label className="block text-[11px] font-semibold text-slate-600 mb-1">Space Type</label>
                <select
                  value={filters.parking_type}
                  onChange={(e) => setFilters({ ...filters, parking_type: e.target.value })}
                  className="w-full px-2.5 py-2 rounded-lg border border-slate-200 text-xs bg-white"
                >
                  <option value="all">All Types</option>
                  <option value="covered">Covered</option>
                  <option value="apartment">Apartment</option>
                  <option value="open">Open</option>
                  <option value="commercial">Commercial</option>
                </select>
              </div>
              <div>
                <label className="block text-[11px] font-semibold text-slate-600 mb-1">Sort By</label>
                <select
                  value={filters.sort_by}
                  onChange={(e) => setFilters({ ...filters, sort_by: e.target.value })}
                  className="w-full px-2.5 py-2 rounded-lg border border-slate-200 text-xs bg-white"
                >
                  <option value="recommended">Recommended</option>
                  <option value="price_asc">Price: Low to High</option>
                  <option value="distance">Nearest First</option>
                </select>
              </div>
            </div>

            <label className="flex items-center gap-2 text-xs font-medium text-slate-700">
              <input
                type="checkbox"
                checked={filters.only_available}
                onChange={(e) => setFilters({ ...filters, only_available: e.target.checked })}
                className="accent-emerald-600 w-4 h-4"
              />
              Show only available spaces for selected time
            </label>
          </div>
        )}

        <button
          type="submit"
          className="w-full py-2.5 rounded-xl bg-emerald-600 hover:bg-emerald-700 text-white text-xs font-bold transition active:scale-[0.98]"
        >
          Apply Search &amp; Filters
        </button>
      </form>

      {loading ? (
        <LoadingState message="Searching live parking database..." />
      ) : error ? (
        <ErrorState message={error} onRetry={() => runSearch()} />
      ) : results.length === 0 ? (
        <EmptyState
          title="No matching parking found"
          subtitle="Try clearing your budget limit or searching another landmark."
          action={
            <button
              onClick={() => {
                const reset = { ...filters, location: '', max_budget: '', max_distance_km: '', parking_type: 'all', only_available: false };
                setFilters(reset);
                runSearch(reset);
              }}
              className="px-4 py-2 rounded-xl bg-emerald-600 text-white text-xs font-bold"
            >
              Reset Filters
            </button>
          }
        />
      ) : (
        <div className="space-y-3.5">
          <p className="text-xs font-semibold text-slate-500">{results.length} parking space(s) found</p>
          {results.map((item) => (
            <ParkingCard
              key={item.id}
              listing={item}
              onBookClick={(l) => navigate(`/book/${l.id}`)}
            />
          ))}
        </div>
      )}
    </MobileLayout>
  );
}
