import React from 'react';
import BottomNav from '../components/BottomNav';
import TopBar from '../components/TopBar';

export default function MobileLayout({
  title,
  subtitle,
  showBack = false,
  rightSlot,
  hideBottomNav = false,
  children,
}) {
  return (
    <div className="mobile-shell">
      {title && <TopBar title={title} subtitle={subtitle} showBack={showBack} rightSlot={rightSlot} />}
      <main className="flex-1 overflow-y-auto px-4 py-4 pb-6">{children}</main>
      {!hideBottomNav && <BottomNav />}
    </div>
  );
}
