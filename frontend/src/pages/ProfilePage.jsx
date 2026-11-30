import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { ArrowLeftRight, Car, LogOut, Mail, Phone, Settings, UserCheck } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import { useAuth } from '../context/AuthContext';

export default function ProfilePage() {
  const { user, updateProfile, logout } = useAuth();
  const navigate = useNavigate();
  const [name, setName] = useState(user?.name || '');
  const [phone, setPhone] = useState(user?.phone || '');
  const [vehicle, setVehicle] = useState(user?.vehicle_number || '');
  const [saved, setSaved] = useState('');
  const [busy, setBusy] = useState(false);

  async function saveChanges(e) {
    e.preventDefault();
    setBusy(true);
    setSaved('');
    try {
      await updateProfile({ name, phone, vehicle_number: vehicle });
      setSaved('Profile updated successfully.');
    } catch (err) {
      setSaved(err.message);
    } finally {
      setBusy(false);
    }
  }

  async function toggleRole() {
    const nextRole = user?.role === 'owner' ? 'customer' : 'owner';
    setBusy(true);
    try {
      await updateProfile({ role: nextRole });
      navigate(nextRole === 'owner' ? '/owner' : '/home', { replace: true });
    } finally {
      setBusy(false);
    }
  }

  return (
    <MobileLayout title="My Profile" subtitle="Account & role preferences" showBack>
      <div className="space-y-4">
        <div className="p-4 rounded-2xl bg-white border border-slate-200 flex items-center gap-3.5 shadow-xs">
          <div className="w-14 h-14 rounded-2xl bg-emerald-600 text-white font-black text-xl flex items-center justify-center">
            {user?.name?.[0]?.toUpperCase() || 'S'}
          </div>
          <div className="min-w-0 flex-1">
            <h2 className="text-base font-extrabold text-slate-900 truncate">{user?.name}</h2>
            <p className="text-xs text-slate-500 flex items-center gap-1 truncate">
              {user?.phone ? (
                <>
                  <Phone className="w-3.5 h-3.5" /> {user.phone}
                </>
              ) : (
                <>
                  <Mail className="w-3.5 h-3.5" /> {user?.email}
                </>
              )}
            </p>
            <span className="inline-flex items-center gap-1 mt-1 px-2.5 py-0.5 rounded-full bg-emerald-50 text-emerald-700 text-[11px] font-bold capitalize">
              <UserCheck className="w-3 h-3" /> {user?.role} Account
            </span>
          </div>
        </div>

        <button
          onClick={toggleRole}
          disabled={busy}
          className="w-full p-3.5 rounded-2xl bg-emerald-50 border border-emerald-200 text-emerald-900 flex items-center justify-between text-xs font-bold active:scale-[0.99] transition"
        >
          <span className="flex items-center gap-2">
            <ArrowLeftRight className="w-4 h-4 text-emerald-600" />
            Switch to {user?.role === 'owner' ? 'Customer' : 'Parking Owner'} Mode
          </span>
          <span className="px-2.5 py-1 rounded-lg bg-white text-emerald-700">Switch</span>
        </button>

        <form onSubmit={saveChanges} className="p-4 rounded-2xl bg-white border border-slate-200 space-y-3 shadow-xs">
          <h3 className="text-xs font-extrabold text-slate-800 uppercase tracking-wide">Edit Details</h3>
          {saved && <div className="p-2.5 rounded-xl bg-emerald-50 text-emerald-800 text-xs font-semibold">{saved}</div>}

          <div>
            <label className="block text-xs font-semibold text-slate-600 mb-1">Full Name</label>
            <input
              type="text"
              value={name}
              onChange={(e) => setName(e.target.value)}
              className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm"
            />
          </div>
          <div>
            <label className="flex items-center gap-1 text-xs font-semibold text-slate-600 mb-1">
              <Phone className="w-3.5 h-3.5" /> Phone
            </label>
            <input
              type="tel"
              value={phone}
              onChange={(e) => setPhone(e.target.value)}
              className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm"
            />
          </div>
          <div>
            <label className="flex items-center gap-1 text-xs font-semibold text-slate-600 mb-1">
              <Car className="w-3.5 h-3.5" /> Default Vehicle Number
            </label>
            <input
              type="text"
              value={vehicle}
              onChange={(e) => setVehicle(e.target.value.toUpperCase())}
              className="w-full px-3 py-2 rounded-xl border border-slate-200 text-sm"
            />
          </div>
          <button
            type="submit"
            disabled={busy}
            className="w-full py-2.5 rounded-xl bg-emerald-600 text-white text-xs font-bold"
          >
            Save Profile
          </button>
        </form>

        <div className="grid grid-cols-2 gap-2.5">
          <button
            onClick={() => navigate('/settings')}
            className="py-3 rounded-xl bg-white border border-slate-200 text-slate-800 text-xs font-bold flex items-center justify-center gap-1.5"
          >
            <Settings className="w-4 h-4" />
            Settings &amp; Language
          </button>
          <button
            onClick={() => {
              logout();
              navigate('/login', { replace: true });
            }}
            className="py-3 rounded-xl bg-rose-50 border border-rose-200 text-rose-700 text-xs font-bold flex items-center justify-center gap-1.5"
          >
            <LogOut className="w-4 h-4" />
            Sign Out
          </button>
        </div>
      </div>
    </MobileLayout>
  );
}
