/** Mean Earth radius in kilometers. */
const EARTH_RADIUS_KM = 6371;

/**
 * True great-circle distance between two lat/long points, in kilometers.
 * SQLite (and therefore D1) has no built-in trig functions, so this can't
 * be computed in SQL — we pre-filter candidates with a cheap bounding box
 * in SQL, then compute exact haversine distance here in JS and sort/limit
 * in application code. Accurate at any scale, including cross-timezone /
 * long-distance comparisons (unlike a flat squared-distance approximation,
 * which distorts badly as longitude degrees shrink towards the poles).
 */
export function haversineKm(lat1: number, lon1: number, lat2: number, lon2: number): number {
  const toRad = (deg: number) => (deg * Math.PI) / 180;

  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);

  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLon / 2) ** 2;

  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

  return EARTH_RADIUS_KM * c;
}

/**
 * Degrees of latitude spanned by [radiusKm] — constant everywhere on Earth.
 * Used to build a cheap SQL bounding-box pre-filter before the exact
 * haversine pass.
 */
export function latDeltaForRadius(radiusKm: number): number {
  return radiusKm / 111.32; // ~111.32 km per degree of latitude
}

/**
 * Degrees of longitude spanned by [radiusKm] at a given latitude — this
 * shrinks towards the poles (a degree of longitude is much narrower near
 * the poles than at the equator), so it must be computed per-latitude
 * rather than treated as a constant like latitude is.
 */
export function lonDeltaForRadius(radiusKm: number, atLat: number): number {
  const kmPerDegreeLon = 111.32 * Math.cos((atLat * Math.PI) / 180);
  // Guard against division by ~0 near the poles.
  return radiusKm / Math.max(kmPerDegreeLon, 0.01);
}
