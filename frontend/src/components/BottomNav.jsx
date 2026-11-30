import React from 'react';
import { NavLink } from 'react-router-dom';
import { CalendarCheck, Home, IndianRupee, LayoutDashboard, ListChecks, MapPin, Search, Sparkles } from 'lucide-react';
import { useAuth } from '../context/AuthContext';
import { t } from '../utils/i18n';

export default function BottomNav() {
  const { user, language } = useAuth();
  const isOwner = user?.role === 'owner';

  const customerItems = [
    { to: '/home', label: t(language, 'home'), icon: Home },
    { to: '/search', label: t(language, 'search'), icon: Search },
    { to: '/map', label: t(language, 'map'), icon: MapPin },
    { to: '/bookings', label: t(language, 'bookings'), icon: CalendarCheck },
    { to: '/assistant', label: t(language, 'ai'), icon: Sparkles },
  ];

  const ownerItems = [
    { to: '/owner', label: t(language, 'dashboard'), icon: LayoutDashboard },
    { to: '/owner/listings', label: t(language, 'listings'), icon: ListChecks },
    { to: '/owner/bookings', label: t(language, 'bookings'), icon: CalendarCheck },
    { to: '/owner/earnings', label: t(language, 'earnings'), icon: IndianRupee },
    { to: '/assistant', label: t(language, 'ai'), icon: Sparkles },
  ];

  const items = isOwner ? ownerItems : customerItems;

  return (
    <nav className="sticky bottom-0 z-30 bg-white/95 backdrop-blur-md border-t border-slate-200 safe-bottom px-2 pt-1.5">
      <div className="grid grid-cols-5 gap-1">
        {items.map((item) => {
          const Icon = item.icon;
          return (
            <NavLink
              key={item.to}
              to={item.to}
              end={item.to === '/owner' || item.to === '/home'}
              className={({ isActive }) =>
                `flex flex-col items-center justify-center py-1.5 px-1 rounded-xl transition text-[11px] font-medium ${
                  isActive
                    ? 'text-emerald-700 bg-emerald-50 font-semibold'
                    : 'text-slate-500 hover:text-slate-800'
                }`
              }
            >
              <Icon className="w-5 h-5 mb-0.5" />
              <span className="truncate max-w-full">{item.label}</span>
            </NavLink>
          );
        })}
      </div>
    </nav>
  );
}
