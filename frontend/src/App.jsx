import React from 'react';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { AuthProvider, useAuth } from './context/AuthContext';
import SplashPage from './pages/SplashPage';
import OnboardingPage from './pages/OnboardingPage';
import RoleSelectPage from './pages/RoleSelectPage';
import LoginPage from './pages/LoginPage';
import RegisterPage from './pages/RegisterPage';
import CustomerHomePage from './pages/CustomerHomePage';
import ParkingSearchPage from './pages/ParkingSearchPage';
import ParkingDetailsPage from './pages/ParkingDetailsPage';
import NearbyMapPage from './pages/NearbyMapPage';
import BookingDetailsPage from './pages/BookingDetailsPage';
import PaymentSimulationPage from './pages/PaymentSimulationPage';
import BookingConfirmationPage from './pages/BookingConfirmationPage';
import CustomerBookingsPage from './pages/CustomerBookingsPage';
import ProfilePage from './pages/ProfilePage';
import SettingsPage from './pages/SettingsPage';
import OwnerDashboardPage from './pages/OwnerDashboardPage';
import OwnerListingsPage from './pages/OwnerListingsPage';
import AddListingPage from './pages/AddListingPage';
import EditListingPage from './pages/EditListingPage';
import OwnerBookingsPage from './pages/OwnerBookingsPage';
import OwnerEarningsPage from './pages/OwnerEarningsPage';
import AssistantPage from './pages/AssistantPage';

function ProtectedRoute({ children, role }) {
  const { isAuthenticated, user, loading } = useAuth();
  if (loading) return <SplashPage />;
  if (!isAuthenticated) return <Navigate to="/login" replace />;
  if (role && user?.role !== role) {
    return <Navigate to={user?.role === 'owner' ? '/owner' : '/home'} replace />;
  }
  return children;
}

export default function App() {
  return (
    <AuthProvider>
      <BrowserRouter>
        <Routes>
          <Route path="/" element={<SplashPage />} />
          <Route path="/onboarding" element={<OnboardingPage />} />
          <Route path="/role-select" element={<RoleSelectPage />} />
          <Route path="/login" element={<LoginPage />} />
          <Route path="/register" element={<RegisterPage />} />

          <Route path="/home" element={<ProtectedRoute><CustomerHomePage /></ProtectedRoute>} />
          <Route path="/search" element={<ProtectedRoute><ParkingSearchPage /></ProtectedRoute>} />
          <Route path="/parking/:id" element={<ProtectedRoute><ParkingDetailsPage /></ProtectedRoute>} />
          <Route path="/map" element={<ProtectedRoute><NearbyMapPage /></ProtectedRoute>} />
          <Route path="/book/:id" element={<ProtectedRoute><BookingDetailsPage /></ProtectedRoute>} />
          <Route path="/payment" element={<ProtectedRoute><PaymentSimulationPage /></ProtectedRoute>} />
          <Route path="/booking-confirmation/:bookingId" element={<ProtectedRoute><BookingConfirmationPage /></ProtectedRoute>} />
          <Route path="/bookings" element={<ProtectedRoute><CustomerBookingsPage /></ProtectedRoute>} />
          <Route path="/profile" element={<ProtectedRoute><ProfilePage /></ProtectedRoute>} />
          <Route path="/settings" element={<ProtectedRoute><SettingsPage /></ProtectedRoute>} />
          <Route path="/assistant" element={<ProtectedRoute><AssistantPage /></ProtectedRoute>} />

          <Route path="/owner" element={<ProtectedRoute role="owner"><OwnerDashboardPage /></ProtectedRoute>} />
          <Route path="/owner/listings" element={<ProtectedRoute role="owner"><OwnerListingsPage /></ProtectedRoute>} />
          <Route path="/owner/add" element={<ProtectedRoute role="owner"><AddListingPage /></ProtectedRoute>} />
          <Route path="/owner/edit/:id" element={<ProtectedRoute role="owner"><EditListingPage /></ProtectedRoute>} />
          <Route path="/owner/bookings" element={<ProtectedRoute role="owner"><OwnerBookingsPage /></ProtectedRoute>} />
          <Route path="/owner/earnings" element={<ProtectedRoute role="owner"><OwnerEarningsPage /></ProtectedRoute>} />

          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </BrowserRouter>
    </AuthProvider>
  );
}
