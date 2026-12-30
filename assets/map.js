(async () => {
  const places = window.PLACES;
  const local = {
    version: 8,
    sources: { land: { type: "geojson", data: window.LAND } },
    layers: [
      { id: "sea", type: "background",
        paint: { "background-color": "#dbe6ec" } },
      { id: "land", type: "fill", source: "land",
        paint: { "fill-color": "#f3f1ea" } },
      { id: "borders", type: "line", source: "land",
        paint: { "line-color": "#b9bfc4", "line-width": 0.7 } },
    ],
  };
  // online basemap when reachable, bundled outline otherwise
  let style = local;
  try {
    const signal = AbortSignal.timeout(5000);
    const res = await fetch(window.MAP_STYLE, { signal });
    if (res.ok) style = await res.json();
  } catch (e) { /* keep the outline */ }

  const bounds = new maplibregl.LngLatBounds();
  places.forEach((p) => bounds.extend([p.lon, p.lat]));
  const fit = { padding: 60, maxZoom: 5 };
  const map = new maplibregl.Map({
    container: "map", style, bounds, fitBoundsOptions: fit,
    cooperativeGestures: true, dragRotate: false,
    attributionControl: { compact: true },
  });
  map.addControl(new maplibregl.NavigationControl({ showCompass: false }));

  // great circle between two places
  const rad = Math.PI / 180;
  const vec = (p) => [
    Math.cos(p.lat * rad) * Math.cos(p.lon * rad),
    Math.cos(p.lat * rad) * Math.sin(p.lon * rad),
    Math.sin(p.lat * rad),
  ];
  const arc = (a, b, n = 64) => {
    const u = vec(a), v = vec(b);
    const dot = u[0] * v[0] + u[1] * v[1] + u[2] * v[2];
    const w = Math.acos(Math.min(1, dot));
    return Array.from({ length: n + 1 }, (_, i) => {
      const t = i / n;
      const s = Math.sin((1 - t) * w) / Math.sin(w);
      const r = Math.sin(t * w) / Math.sin(w);
      const [x, y, z] = u.map((c, k) => s * c + r * v[k]);
      return [Math.atan2(y, x) / rad,
              Math.atan2(z, Math.hypot(x, y)) / rad];
    });
  };
  const stops = places.slice();
  const now = places.find((p) => p.now);
  if (now && stops[stops.length - 1] !== now) stops.push(now);
  const lines = stops.slice(1).map((b, i) => arc(stops[i], b));

  map.on("load", () => {
    map.addSource("path", {
      type: "geojson",
      data: { type: "Feature", properties: {},
              geometry: { type: "MultiLineString", coordinates: lines } },
    });
    map.addLayer({ id: "path", type: "line", source: "path",
      paint: { "line-color": "#1f5a86", "line-width": 1.6,
               "line-dasharray": [3, 2] } });
  });

  const markers = {};
  places.forEach((p) => {
    const el = document.createElement("div");
    el.className = p.now ? "pin now" : "pin";
    const popup = new maplibregl.Popup({ offset: 12, closeButton: false })
      .setText(p.city);
    markers[p.id] = new maplibregl.Marker({ element: el })
      .setLngLat([p.lon, p.lat]).setPopup(popup).addTo(map);
  });

  const closeAll = () =>
    Object.values(markers).forEach((m) => m.getPopup().remove());
  document.querySelectorAll("[data-place]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const m = markers[btn.dataset.place];
      closeAll();
      map.flyTo({ center: m.getLngLat(), zoom: 6, duration: 1400 });
      m.togglePopup();
    });
  });
  document.getElementById("map-all").addEventListener("click", () => {
    closeAll();
    map.fitBounds(bounds, fit);
  });
})();
