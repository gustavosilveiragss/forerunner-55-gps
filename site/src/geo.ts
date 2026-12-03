export type LatLon = { lat: number; lon: number };
export type LocalPoint = { x: number; y: number };

const earthRadiusMeters = 6371008.8;
const microDegreesPerDegree = 1e6;
const halfTurnDegrees = 180;
const fullTurnDegrees = 360;
const degreesPerRadian = halfTurnDegrees / Math.PI;
export const metersPerDegree = earthRadiusMeters / degreesPerRadian;

const toRadians = (degrees: number): number => degrees / degreesPerRadian;

export function distanceMeters(from: LatLon, to: LatLon): number {
    const fromLat = toRadians(from.lat);
    const toLat = toRadians(to.lat);
    const deltaLat = toLat - fromLat;
    const deltaLon = toRadians(to.lon - from.lon);

    const haversine = Math.sin(deltaLat / 2) ** 2 + Math.cos(fromLat) * Math.cos(toLat) * Math.sin(deltaLon / 2) ** 2;

    return 2 * earthRadiusMeters * Math.asin(Math.sqrt(haversine));
}

export function bearingDegrees(from: LatLon, to: LatLon): number {
    const fromLat = toRadians(from.lat);
    const toLat = toRadians(to.lat);
    const deltaLon = toRadians(to.lon - from.lon);

    const east = Math.sin(deltaLon) * Math.cos(toLat);
    const north = Math.cos(fromLat) * Math.sin(toLat) - Math.sin(fromLat) * Math.cos(toLat) * Math.cos(deltaLon);

    return (Math.atan2(east, north) * degreesPerRadian + fullTurnDegrees) % fullTurnDegrees;
}

// Positivo vira à direita (sentido horário), negativo à esquerda, no intervalo [-180, 180).
export function signedTurnDegrees(fromBearing: number, toBearing: number): number {
    const threeHalfTurns = fullTurnDegrees + halfTurnDegrees;

    return ((toBearing - fromBearing + threeHalfTurns) % fullTurnDegrees) - halfTurnDegrees;
}

export function localMetersProjector(points: LatLon[]): (point: LatLon) => LocalPoint {
    const origin = points[0] ?? { lat: 0, lon: 0 };
    const lonScale = Math.cos(toRadians(origin.lat));

    return (point) => ({
        x: (point.lon - origin.lon) * metersPerDegree * lonScale,
        y: (point.lat - origin.lat) * metersPerDegree,
    });
}

export const toMicroDegrees = (degrees: number): number => Math.round(degrees * microDegreesPerDegree);

export const fromMicroDegrees = (microDegrees: number): number => microDegrees / microDegreesPerDegree;

export function quantizePoint(point: LatLon): LatLon {
    return { lat: fromMicroDegrees(toMicroDegrees(point.lat)), lon: fromMicroDegrees(toMicroDegrees(point.lon)) };
}

export function distanceToSegment(point: LocalPoint, start: LocalPoint, end: LocalPoint): number {
    const spanX = end.x - start.x;
    const spanY = end.y - start.y;
    const spanSquared = spanX ** 2 + spanY ** 2;
    const fraction = spanSquared === 0 ? 0 : ((point.x - start.x) * spanX + (point.y - start.y) * spanY) / spanSquared;
    const clamped = Math.min(Math.max(fraction, 0), 1);

    return Math.hypot(point.x - (start.x + spanX * clamped), point.y - (start.y + spanY * clamped));
}
