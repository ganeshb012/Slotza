import React, { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import MobileLayout from '../layouts/MobileLayout';
import { ErrorState, LoadingState } from '../components/StateViews';
import { apiRequest } from '../services/api';

export default function EditListingPage() {
  const { id } = useParams();
  const navigate = useNavigate();
  const [form, setForm] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    apiRequest(`/api/parking/${id}`)
      .then((data) => {
        const firstSlot = data.availability_slots?.[0] || { start_time: '06:00', end_time: '23:00' };
        setForm({
          title: data.title,
          description: data.description,
          address: data.address,
          landmark: data.landmark,
          hourly_rate: data.hourly_rate,
          total_slots: data.total_slots,
          parking_type: data.parking_type,
          is_active: data.is_active,
          start_time: firstSlot.start_time,
          end_time: firstSlot.end_time,
        });
      })
      .catch((err) => setError(err.message))
      .finally(() => setLoading(false));
  }, [id]);

  async function handleSave(e) {
    e.preventDefault();
    setSaving(true);
    setError('');
    try {
      await apiRequest(`/api/owners/listings/${id}`, {
        method: 'PUT',
        body: {
          title: form.title,
          description: form.description,
          address: form.address,
          landmark: form.landmark,
          hourly_rate: Number(form.hourly_rate),
          total_slots: Number(form.total_slots),
          parking_type: form.parking_type,
          is_active: form.is_active,
          availability_slots: [
            {
              day_of_week: 'all',
              start_time: form.start_time,
              end_time: form.end_time,
              is_available: true,
            },
          ],
        },
      });
      navigate('/owner/listings', { replace: true });
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  }

  return (
    <MobileLayout title="Edit Listing" showBack>
      {loading ? (
        <LoadingState message="Loading listing..." />
      ) : error && !form ? (
        <ErrorState message={error} />
      ) : form ? (
        <form onSubmit={handleSave} className="space-y-4">
          {error && <div className="p-3 rounded-xl bg-rose-50 text-rose-800 text-xs">{error}</div>}
          <div className="p-4 rounded-2xl bg-white border border-slate-200 space-y-3 shadow-xs">
            <div>
              <label className="block text-xs font-bold text-slate-700 mb-1">Title</label>
              <input
                type="text"
                required
                value={form.title}
                onChange={(e) => setForm({ ...form, title: e.target.value })}
                className="w-full px-3 py-2.5 rounded-xl border border-slate-200 text-sm"
              />
            </div>
            <div>
              <label className="block text-xs font-bold text-slate-700 mb-1">Address</label>
              <input
                type="text"
                required
                value={form.address}
                onChange={(e) => setForm({ ...form, address: e.target.value })}
                className="w-full px-3 py-2.5 rounded-xl border border-slate-200 text-sm"
              />
            </div>
            <div className="grid grid-cols-2 gap-2.5">
              <div>
                <label className="block text-xs font-bold text-slate-700 mb-1">Hourly Rate (₹)</label>
                <input
                  type="number"
                  required
                  min="5"
                  value={form.hourly_rate}
                  onChange={(e) => setForm({ ...form, hourly_rate: e.target.value })}
                  className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm"
                />
              </div>
              <div>
                <label className="block text-xs font-bold text-slate-700 mb-1">Slots</label>
                <input
                  type="number"
                  required
                  min="1"
                  value={form.total_slots}
                  onChange={(e) => setForm({ ...form, total_slots: e.target.value })}
                  className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm"
                />
              </div>
            </div>
            <div className="grid grid-cols-2 gap-2.5">
              <div>
                <label className="block text-xs font-bold text-slate-700 mb-1">Start Time</label>
                <input
                  type="time"
                  value={form.start_time}
                  onChange={(e) => setForm({ ...form, start_time: e.target.value })}
                  className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm"
                />
              </div>
              <div>
                <label className="block text-xs font-bold text-slate-700 mb-1">End Time</label>
                <input
                  type="time"
                  value={form.end_time}
                  onChange={(e) => setForm({ ...form, end_time: e.target.value })}
                  className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm"
                />
              </div>
            </div>
            <label className="flex items-center gap-2 text-xs font-bold text-slate-800 pt-1">
              <input
                type="checkbox"
                checked={form.is_active}
                onChange={(e) => setForm({ ...form, is_active: e.target.checked })}
                className="w-4 h-4 accent-emerald-600"
              />
              Listing is Active and visible to customers
            </label>
          </div>
          <button
            type="submit"
            disabled={saving}
            className="w-full py-3.5 rounded-2xl bg-emerald-600 text-white font-extrabold text-sm"
          >
            {saving ? 'Saving...' : 'Save Changes'}
          </button>
        </form>
      ) : null}
    </MobileLayout>
  );
}
