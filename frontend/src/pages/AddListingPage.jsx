import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Camera, Crosshair } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import { apiRequest } from '../services/api';

export default function AddListingPage() {
  const navigate = useNavigate();
  const [form, setForm] = useState({
    title: '',
    description: '',
    address: '',
    landmark: '',
    city: 'Pune',
    latitude: 18.5622,
    longitude: 73.9167,
    parking_type: 'apartment',
    vehicle_type: 'car_bike',
    hourly_rate: 25,
    total_slots: 1,
    image_url: '/demo/residential-society.svg',
    amenities: 'CCTV,Gated Society,Security Guard',
    start_time: '07:00',
    end_time: '22:00',
  });
  const [uploading, setUploading] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState('');

  async function handlePhotoUpload(e) {
    const file = e.target.files?.[0];
    if (!file) return;
    setUploading(true);
    try {
      const fd = new FormData();
      fd.append('file', file);
      const res = await apiRequest('/api/owners/upload-photo', {
        method: 'POST',
        body: fd,
        isFormData: true,
      });
      setForm((prev) => ({ ...prev, image_url: res.image_url }));
    } catch (err) {
      setError(err.message);
    } finally {
      setUploading(false);
    }
  }

  function detectCoords() {
    if (!navigator.geolocation) return;
    navigator.geolocation.getCurrentPosition((pos) => {
      setForm((prev) => ({
        ...prev,
        latitude: Number(pos.coords.latitude.toFixed(5)),
        longitude: Number(pos.coords.longitude.toFixed(5)),
      }));
    });
  }

  async function handleSubmit(e) {
    e.preventDefault();
    setSubmitting(true);
    setError('');
    try {
      await apiRequest('/api/owners/listings', {
        method: 'POST',
        body: {
          title: form.title,
          description: form.description,
          address: form.address,
          landmark: form.landmark,
          city: form.city,
          latitude: Number(form.latitude),
          longitude: Number(form.longitude),
          parking_type: form.parking_type,
          vehicle_type: form.vehicle_type,
          hourly_rate: Number(form.hourly_rate),
          total_slots: Number(form.total_slots),
          image_url: form.image_url,
          amenities: form.amenities.split(',').map((s) => s.trim()).filter(Boolean),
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
      setSubmitting(false);
    }
  }

  return (
    <MobileLayout title="Add Parking Space" subtitle="Publish your slot in seconds" showBack>
      <form onSubmit={handleSubmit} className="space-y-4">
        {error && <div className="p-3 rounded-xl bg-rose-50 text-rose-800 text-xs font-semibold">{error}</div>}

        <div className="p-4 rounded-2xl bg-white border border-slate-200 space-y-3 shadow-xs">
          <div>
            <label className="block text-xs font-bold text-slate-700 mb-1">Parking Title</label>
            <input
              type="text"
              required
              value={form.title}
              onChange={(e) => setForm({ ...form, title: e.target.value })}
              placeholder="e.g. Sunview Society Covered Slot"
              className="w-full px-3 py-2.5 rounded-xl border border-slate-200 text-sm"
            />
          </div>

          <div>
            <label className="block text-xs font-bold text-slate-700 mb-1">Description</label>
            <textarea
              rows={2}
              value={form.description}
              onChange={(e) => setForm({ ...form, description: e.target.value })}
              placeholder="Shaded stilt parking with CCTV and easy exit..."
              className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm"
            />
          </div>

          <div>
            <label className="block text-xs font-bold text-slate-700 mb-1">Full Address</label>
            <input
              type="text"
              required
              value={form.address}
              onChange={(e) => setForm({ ...form, address: e.target.value })}
              placeholder="Viman Nagar, Near Phoenix Mall"
              className="w-full px-3 py-2.5 rounded-xl border border-slate-200 text-sm"
            />
          </div>

          <div className="grid grid-cols-2 gap-2.5">
            <div>
              <label className="block text-xs font-bold text-slate-700 mb-1">Nearby Landmark</label>
              <input
                type="text"
                value={form.landmark}
                onChange={(e) => setForm({ ...form, landmark: e.target.value })}
                placeholder="Phoenix Mall"
                className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm"
              />
            </div>
            <div>
              <label className="block text-xs font-bold text-slate-700 mb-1">City</label>
              <input
                type="text"
                value={form.city}
                onChange={(e) => setForm({ ...form, city: e.target.value })}
                className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm"
              />
            </div>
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
              <label className="block text-xs font-bold text-slate-700 mb-1">Total Slots</label>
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
              <label className="block text-xs font-bold text-slate-700 mb-1">Parking Type</label>
              <select
                value={form.parking_type}
                onChange={(e) => setForm({ ...form, parking_type: e.target.value })}
                className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm bg-white"
              >
                <option value="apartment">Apartment</option>
                <option value="covered">Covered</option>
                <option value="open">Open</option>
                <option value="commercial">Commercial</option>
              </select>
            </div>
            <div>
              <label className="block text-xs font-bold text-slate-700 mb-1">Vehicles</label>
              <select
                value={form.vehicle_type}
                onChange={(e) => setForm({ ...form, vehicle_type: e.target.value })}
                className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm bg-white"
              >
                <option value="car_bike">Car &amp; Bike</option>
                <option value="car">Car Only</option>
                <option value="bike">Bike Only</option>
                <option value="suv">SUV</option>
              </select>
            </div>
          </div>

          <div className="grid grid-cols-2 gap-2.5">
            <div>
              <label className="block text-xs font-bold text-slate-700 mb-1">Available From</label>
              <input
                type="time"
                value={form.start_time}
                onChange={(e) => setForm({ ...form, start_time: e.target.value })}
                className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm"
              />
            </div>
            <div>
              <label className="block text-xs font-bold text-slate-700 mb-1">Available Until</label>
              <input
                type="time"
                value={form.end_time}
                onChange={(e) => setForm({ ...form, end_time: e.target.value })}
                className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm"
              />
            </div>
          </div>

          <div>
            <div className="flex items-center justify-between mb-1">
              <label className="text-xs font-bold text-slate-700">Location Coordinates</label>
              <button type="button" onClick={detectCoords} className="text-[11px] font-bold text-emerald-700 flex items-center gap-1">
                <Crosshair className="w-3 h-3" /> Use GPS
              </button>
            </div>
            <div className="grid grid-cols-2 gap-2">
              <input
                type="number"
                step="0.0001"
                value={form.latitude}
                onChange={(e) => setForm({ ...form, latitude: e.target.value })}
                className="w-full px-3 py-2 rounded-xl border border-slate-200 text-xs"
              />
              <input
                type="number"
                step="0.0001"
                value={form.longitude}
                onChange={(e) => setForm({ ...form, longitude: e.target.value })}
                className="w-full px-3 py-2 rounded-xl border border-slate-200 text-xs"
              />
            </div>
          </div>

          <div>
            <label className="block text-xs font-bold text-slate-700 mb-1">Upload Parking Photo</label>
            <label className="flex items-center justify-center gap-2 p-3 rounded-xl border-2 border-dashed border-emerald-200 bg-emerald-50/50 text-xs font-bold text-emerald-800 cursor-pointer">
              <Camera className="w-4 h-4" />
              {uploading ? 'Uploading...' : 'Choose Photo (or keep default preview)'}
              <input type="file" accept="image/*" onChange={handlePhotoUpload} className="hidden" />
            </label>
          </div>
        </div>

        <button
          type="submit"
          disabled={submitting}
          className="w-full py-3.5 rounded-2xl bg-emerald-600 hover:bg-emerald-700 disabled:opacity-60 text-white font-extrabold text-sm shadow-md"
        >
          {submitting ? 'Publishing Listing...' : 'Publish Parking Listing'}
        </button>
      </form>
    </MobileLayout>
  );
}
