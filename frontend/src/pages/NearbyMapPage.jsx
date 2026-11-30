import React, { useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import L from 'leaflet';
import { Crosshair, MapPin, Search } from 'lucide-react';
import { Geolocation } from '@capacitor/geolocation';
import MobileLayout from '../layouts/MobileLayout';
import { apiRequest } from '../services/api';

export default function NearbyMapPage() {
  const mapContainerRef = useRef(null);
  const mapInstanceRef = useRef(null);
  const markersLayerRef = useRef(null);

  const [center, setCenter] = useState({ lat: 18.5362, lng: 73.885 });
  const [query, setQuery] = useState('');
  const [listings, setListings] = useState([]);
  const [selected, setSelected] = useState(null);
  const [gpsNotice, setGpsNotice] = useState('');
  const navigate = useNavigate();

  async function fetchSpots(lat = center.lat, lng = center.lng, location = query) {
    try {
      const params = new URLSearchParams({ lat: String(lat), lng: String(lng) });
      if (location.trim()) params.set('location', location.trim());
      const data = await apiRequest(`/api/parking/search?${params.toString()}`);
      setListings(data);
      if (data.length > 0) setSelected(data[0]);
    } catch {
      // handled gracefully
    }
  }

  useEffect(() => {
    if (!mapContainerRef.current || mapInstanceRef.current) return;
    const map = L.map(mapContainerRef.current, { zoomControl: false }).setView([center.lat, center.lng], 13);
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      attribution: '&copy; OpenStreetMap contributors',
      maxZoom: 19,
    }).addTo(map);
    markersLayerRef.current = L.layerGroup().addTo(map);
    mapInstanceRef.current = map;

    fetchSpots();

    return () => {
      map.remove();
      mapInstanceRef.current = null;
    };
  }, []);

  useEffect(() => {
    const layer = markersLayerRef.current;
    const map = mapInstanceRef.current;
    if (!layer || !map) return;

    layer.clearLayers();
    listings.forEach((spot) => {
      const icon = L.divIcon({
        className: 'slotza-map-pin',
        html: `<div style="background:#16a34a;color:#fff;font-weight:800;font-size:11px;padding:4px 8px;border-radius:999px;border:2px solid #fff;box-shadow:0 3px 8px rgba(0,0,0,0.25);white-space:nowrap;">₹${Math.round(
          spot.hourly_rate
        )}</div>`,
        iconSize: [48, 26],
        iconAnchor: [24, 13],
      });
      const marker = L.marker([spot.latitude, spot.longitude], { icon }).addTo(layer);
      marker.on('click', () => {
        setSelected(spot);
        map.panTo([spot.latitude, spot.longitude]);
      });
    });
  }, [listings]);

  async function detectGps() {
    setGpsNotice('Checking device location...');
    try {
      const pos = await Geolocation.getCurrentPosition({ timeout: 5000 });
      const lat = pos.coords.latitude;
      const lng = pos.coords.longitude;
      setCenter({ lat, lng });
      mapInstanceRef.current?.setView([lat, lng], 14);
      setGpsNotice('Centered on your live GPS coordinates.');
      fetchSpots(lat, lng, query);
    } catch {
      if (navigator.geolocation) {
        navigator.geolocation.getCurrentPosition(
          (p) => {
            const { latitude: lat, longitude: lng } = p.coords;
            setCenter({ lat, lng });
            mapInstanceRef.current?.setView([lat, lng], 14);
            setGpsNotice('Centered on browser location.');
            fetchSpots(lat, lng, query);
          },
          () => {
            setGpsNotice('GPS unavailable — showing Pune demo zone. Use search fallback above.');
          },
          { timeout: 4000 }
        );
      } else {
        setGpsNotice('GPS unavailable — showing Pune demo zone. Use search fallback above.');
      }
    }
  }

  return (
    <MobileLayout title="Nearby Map" subtitle="OpenStreetMap • No paid API key" showBack>
      <div className="space-y-3">
        <form
          onSubmit={(e) => {
            e.preventDefault();
            fetchSpots(center.lat, center.lng, query);
          }}
          className="flex gap-2"
        >
          <div className="relative flex-1">
            <Search className="w-4 h-4 text-slate-400 absolute left-3 top-3" />
            <input
              type="text"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder="Search area fallback (Phoenix Mall, Station...)"
              className="w-full pl-9 pr-3 py-2.5 rounded-xl bg-white border border-slate-200 text-xs focus:outline-none focus:ring-2 focus:ring-emerald-500"
            />
          </div>
          <button
            type="button"
            onClick={detectGps}
            className="px-3 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-700 flex items-center justify-center active:scale-95"
            aria-label="Use my location"
          >
            <Crosshair className="w-4 h-4" />
          </button>
        </form>

        {gpsNotice && <p className="text-[11px] text-slate-500 px-1">{gpsNotice}</p>}

        <div className="relative rounded-2xl overflow-hidden border border-slate-200 shadow-sm h-[320px] bg-emerald-50">
          <div ref={mapContainerRef} className="w-full h-full" />
        </div>

        {selected && (
          <div className="p-4 rounded-2xl bg-white border border-emerald-200 shadow-sm">
            <div className="flex items-start justify-between gap-2">
              <div className="min-w-0">
                <h3 className="text-sm font-extrabold text-slate-900 truncate">{selected.title}</h3>
                <p className="text-xs text-slate-500 flex items-center gap-1 mt-0.5 truncate">
                  <MapPin className="w-3.5 h-3.5 text-emerald-600 shrink-0" />
                  {selected.address}
                </p>
              </div>
              <span className="text-sm font-extrabold text-emerald-700 shrink-0">
                ₹{Math.round(selected.hourly_rate)}/hr
              </span>
            </div>
            <div className="flex gap-2 mt-3">
              <button
                onClick={() => navigate(`/parking/${selected.id}`)}
                className="flex-1 py-2 rounded-xl bg-slate-100 text-slate-800 text-xs font-bold"
              >
                Details
              </button>
              <button
                onClick={() => navigate(`/book/${selected.id}`)}
                className="flex-1 py-2 rounded-xl bg-emerald-600 text-white text-xs font-bold"
              >
                Book Slot
              </button>
            </div>
          </div>
        )}
      </div>
    </MobileLayout>
  );
}
