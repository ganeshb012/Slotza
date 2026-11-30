import React, { createContext, useContext, useEffect, useState } from 'react';
import { apiRequest } from '../services/api';

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [user, setUser] = useState(() => {
    try {
      const saved = localStorage.getItem('slotza_user');
      return saved ? JSON.parse(saved) : null;
    } catch {
      return null;
    }
  });
  const [token, setToken] = useState(() => localStorage.getItem('slotza_token') || null);
  const [language, setLanguage] = useState(() => localStorage.getItem('slotza_lang') || 'en');
  const [loading, setLoading] = useState(Boolean(localStorage.getItem('slotza_token')));

  useEffect(() => {
    if (!token) {
      setLoading(false);
      return;
    }
    apiRequest('/api/auth/me', { token })
      .then((me) => {
        setUser(me);
        localStorage.setItem('slotza_user', JSON.stringify(me));
        if (me.preferred_language) {
          setLanguage(me.preferred_language);
          localStorage.setItem('slotza_lang', me.preferred_language);
        }
      })
      .catch((err) => {
        if (err?.status === 401) {
          logout();
        }
      })
      .finally(() => setLoading(false));
  }, []);

  function saveAuth(authResp) {
    setToken(authResp.access_token);
    setUser(authResp.user);
    localStorage.setItem('slotza_token', authResp.access_token);
    localStorage.setItem('slotza_user', JSON.stringify(authResp.user));
    if (authResp.user?.preferred_language) {
      setLanguage(authResp.user.preferred_language);
      localStorage.setItem('slotza_lang', authResp.user.preferred_language);
    }
  }

  async function sendOtp(phone) {
    return apiRequest('/api/auth/otp/send', {
      method: 'POST',
      body: { phone },
    });
  }

  async function verifyOtp(phone, otp) {
    const resp = await apiRequest('/api/auth/otp/verify', {
      method: 'POST',
      body: { phone, otp },
    });
    if (!resp.requires_registration && resp.access_token && resp.user) {
      saveAuth(resp);
    }
    return resp;
  }

  async function completeOtpRegistration(payload) {
    const resp = await apiRequest('/api/auth/otp/complete', {
      method: 'POST',
      body: payload,
    });
    saveAuth(resp);
    return resp.user;
  }

  async function googleSignIn(payload) {
    const resp = await apiRequest('/api/auth/google', {
      method: 'POST',
      body: payload,
    });
    if (!resp.requires_registration && resp.access_token && resp.user) {
      saveAuth(resp);
    }
    return resp;
  }

  async function completeGoogleRegistration(payload) {
    const resp = await apiRequest('/api/auth/google/complete', {
      method: 'POST',
      body: payload,
    });
    saveAuth(resp);
    return resp.user;
  }

  async function login(email, password) {
    const resp = await apiRequest('/api/auth/login', {
      method: 'POST',
      body: { email, password },
    });
    saveAuth(resp);
    return resp.user;
  }

  async function register(payload) {
    const resp = await apiRequest('/api/auth/register', {
      method: 'POST',
      body: payload,
    });
    saveAuth(resp);
    return resp.user;
  }

  async function updateProfile(payload) {
    const resp = await apiRequest('/api/auth/me', {
      method: 'PATCH',
      body: payload,
    });
    saveAuth(resp);
    return resp.user;
  }

  async function changeLanguage(lang) {
    setLanguage(lang);
    localStorage.setItem('slotza_lang', lang);
    if (token) {
      try {
        await updateProfile({ preferred_language: lang });
      } catch {
        // keep local language even if offline
      }
    }
  }

  function logout() {
    setToken(null);
    setUser(null);
    localStorage.removeItem('slotza_token');
    localStorage.removeItem('slotza_user');
  }

  return (
    <AuthContext.Provider
      value={{
        user,
        token,
        language,
        loading,
        isAuthenticated: Boolean(user && token),
        sendOtp,
        verifyOtp,
        completeOtpRegistration,
        googleSignIn,
        completeGoogleRegistration,
        login,
        register,
        updateProfile,
        changeLanguage,
        logout,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  return useContext(AuthContext);
}
