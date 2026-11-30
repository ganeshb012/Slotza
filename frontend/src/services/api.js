import { Capacitor } from '@capacitor/core';

export function getDefaultApiBase() {
  const saved = localStorage.getItem('slotza_api_url');
  if (saved) return saved.replace(/\/+$/, '');
  if (import.meta.env.VITE_API_URL) return import.meta.env.VITE_API_URL.replace(/\/+$/, '');
  try {
    if (Capacitor.isNativePlatform()) {
      return 'http://10.0.2.2:8000';
    }
  } catch {
    // web environment
  }
  return '';
}

export function setCustomApiBase(url) {
  if (!url) {
    localStorage.removeItem('slotza_api_url');
  } else {
    localStorage.setItem('slotza_api_url', url.trim().replace(/\/+$/, ''));
  }
}

export async function apiRequest(path, { method = 'GET', body, token, isFormData = false } = {}) {
  const base = getDefaultApiBase();
  const url = `${base}${path}`;
  const headers = {};
  const activeToken = token || localStorage.getItem('slotza_token');
  if (activeToken) {
    headers.Authorization = `Bearer ${activeToken}`;
  }
  if (!isFormData && body !== undefined) {
    headers['Content-Type'] = 'application/json';
  }

  const res = await fetch(url, {
    method,
    headers,
    body: isFormData ? body : body !== undefined ? JSON.stringify(body) : undefined,
  });

  const text = await res.text();
  let data = null;
  try {
    data = text ? JSON.parse(text) : null;
  } catch {
    data = { detail: text };
  }

  if (!res.ok) {
    const err = new Error(data?.detail || `Request failed (${res.status})`);
    err.status = res.status;
    throw err;
  }
  return data;
}

export function resolveAssetUrl(path) {
  if (!path) return '/demo/phoenix-mall.svg';
  if (path.startsWith('http://') || path.startsWith('https://') || path.startsWith('/demo/')) {
    return path;
  }
  const base = getDefaultApiBase();
  return `${base}${path}`;
}
