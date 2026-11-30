import React, { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Edit3, MapPin, Plus, Power } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import StatusBadge from '../components/StatusBadge';
import { EmptyState, ErrorState, LoadingState } from '../components/StateViews';
import { apiRequest, resolveAssetUrl } from '../services/api';

export default function OwnerListingsPage() {
  const [listings, setListings] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const navigate = useNavigate();

  async function loadListings() {
    setLoading(true);
    setError('');
    try {
      const data = await apiRequest('/api/owners/listings');
      setListings(data);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadListings();
  }, []);

  async function toggleActive(item) {
    try {
      await apiRequest(`/api/owners/listings/${item.id}`, {
        method: 'PUT',
        body: { is_active: !item.is_active },
      });
      await loadListings();
    } catch (err) {
      alert(err.message);
    }
  }

  return (
    <MobileLayout
      title="My Parking Spaces"
      subtitle="Manage rates & availability"
      rightSlot={
        <button
          onClick={() => navigate('/owner/add')}
          className="px-3 py-1.5 rounded-xl bg-emerald-600 text-white text-xs font-bold flex items-center gap-1"
        >
          <Plus className="w-3.5 h-3.5" /> Add
        </button>
      }
    >
      {loading ? (
        <LoadingState message="Loading your listings..." />
      ) : error ? (
        <ErrorState message={error} onRetry={loadListings} />
      ) : listings.length === 0 ? (
        <EmptyState
          title="No parking listings yet"
          subtitle="List your residential or commercial space to start earning."
          action={
            <button onClick={() => navigate('/owner/add')} className="px-4 py-2 rounded-xl bg-emerald-600 text-white text-xs font-bold">
              Add First Listing
            </button>
          }
        />
      ) : (
        <div className="space-y-3">
          {listings.map((item) => (
            <div key={item.id} className="p-3.5 rounded-2xl bg-white border border-slate-200 shadow-xs flex gap-3">
              <img
                src={resolveAssetUrl(item.image_url)}
                alt={item.title}
                className="w-20 h-20 rounded-xl object-cover bg-emerald-900 shrink-0"
              />
              <div className="flex-1 min-w-0">
                <div className="flex items-start justify-between gap-2">
                  <h3 className="text-sm font-extrabold text-slate-900 truncate">{item.title}</h3>
                  <StatusBadge status={item.is_active ? 'active' : 'inactive'} />
                </div>
                <p className="text-[11px] text-slate-500 flex items-center gap-1 mt-0.5 truncate">
                  <MapPin className="w-3 h-3 text-emerald-600 shrink-0" />
                  {item.address}
                </p>
                <div className="flex items-center justify-between mt-2.5">
                  <span className="text-xs font-extrabold text-emerald-700">
                    ₹{Math.round(item.hourly_rate)}/hr • {item.total_slots} slot(s)
                  </span>
                  <div className="flex gap-1.5">
                    <button
                      onClick={() => navigate(`/owner/edit/${item.id}`)}
                      className="px-2.5 py-1 rounded-lg bg-slate-100 text-slate-800 text-[11px] font-bold flex items-center gap-1"
                    >
                      <Edit3 className="w-3 h-3" /> Edit
                    </button>
                    <button
                      onClick={() => toggleActive(item)}
                      className="px-2.5 py-1 rounded-lg bg-emerald-50 text-emerald-800 text-[11px] font-bold flex items-center gap-1"
                    >
                      <Power className="w-3 h-3" /> {item.is_active ? 'Pause' : 'Enable'}
                    </button>
                  </div>
                </div>
              </div>
            </div>
          ))}
        </div>
      )}
    </MobileLayout>
  );
}
