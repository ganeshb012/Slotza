import React, { useEffect, useState } from 'react';
import { IndianRupee, TrendingUp } from 'lucide-react';
import MobileLayout from '../layouts/MobileLayout';
import StatusBadge from '../components/StatusBadge';
import { ErrorState, LoadingState } from '../components/StateViews';
import { apiRequest } from '../services/api';

export default function OwnerEarningsPage() {
  const [summary, setSummary] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  async function loadEarnings() {
    setLoading(true);
    setError('');
    try {
      const data = await apiRequest('/api/owners/earnings');
      setSummary(data);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadEarnings();
  }, []);

  return (
    <MobileLayout title="Earnings & Payouts" subtitle="Transparent 88% / 12% split">
      {loading ? (
        <LoadingState message="Calculating owner earnings..." />
      ) : error ? (
        <ErrorState message={error} onRetry={loadEarnings} />
      ) : summary ? (
        <div className="space-y-4">
          <div className="p-5 rounded-2xl bg-gradient-to-br from-emerald-700 to-emerald-600 text-white shadow-md">
            <div className="flex items-center justify-between">
              <span className="text-xs text-emerald-100 font-semibold">Total Net Owner Earnings</span>
              <TrendingUp className="w-4 h-4 text-emerald-200" />
            </div>
            <div className="text-3xl font-black mt-1">₹{summary.total_net_earnings}</div>
            <div className="grid grid-cols-2 gap-2 mt-4 pt-3 border-t border-white/15 text-xs">
              <div>
                <div className="text-emerald-100">This Week</div>
                <div className="font-extrabold text-sm">₹{summary.this_week_earnings}</div>
              </div>
              <div>
                <div className="text-emerald-100">This Month</div>
                <div className="font-extrabold text-sm">₹{summary.this_month_earnings}</div>
              </div>
            </div>
          </div>

          <div className="p-4 rounded-2xl bg-white border border-slate-200 shadow-xs space-y-2 text-xs">
            <div className="font-extrabold text-slate-900 uppercase tracking-wide">Commission Breakdown</div>
            <div className="flex justify-between text-slate-600">
              <span>Gross Booking Revenue</span>
              <span className="font-bold text-slate-900">₹{summary.total_gross_revenue}</span>
            </div>
            <div className="flex justify-between text-slate-600">
              <span>Slotza Platform Fee ({Math.round(summary.commission_rate * 100)}%)</span>
              <span className="font-bold text-rose-600">-₹{summary.total_platform_commission}</span>
            </div>
            <div className="flex justify-between pt-2 border-t border-slate-100 text-sm font-extrabold text-emerald-700">
              <span>Net Payout to You</span>
              <span>₹{summary.total_net_earnings}</span>
            </div>
          </div>

          <div>
            <h3 className="text-sm font-extrabold text-slate-900 mb-2.5">Completed &amp; Active Transactions</h3>
            <div className="space-y-2.5">
              {summary.recent_transactions.map((tx) => (
                <div key={tx.id} className="p-3.5 rounded-2xl bg-white border border-slate-200 flex items-center justify-between gap-2 shadow-xs">
                  <div className="flex items-center gap-2.5 min-w-0">
                    <div className="w-9 h-9 rounded-xl bg-emerald-50 text-emerald-700 flex items-center justify-center shrink-0">
                      <IndianRupee className="w-4 h-4" />
                    </div>
                    <div className="min-w-0">
                      <div className="text-xs font-bold text-slate-900 truncate">{tx.listing_title}</div>
                      <div className="text-[11px] text-slate-500">{tx.booking_date} • {tx.duration_hours}h</div>
                    </div>
                  </div>
                  <div className="text-right shrink-0">
                    <div className="text-xs font-extrabold text-emerald-700">+₹{tx.owner_earnings}</div>
                    <StatusBadge status={tx.status} />
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>
      ) : null}
    </MobileLayout>
  );
}
