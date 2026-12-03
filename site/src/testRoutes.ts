import { type LatLon } from "./geo";
import { walk, type Leg } from "./walk";

const start: LatLon = { lat: -20.04, lon: -45.28 };
const stepMeters = 10;

// Mesmo começo nas três rotas: esquerda aos 94 m e direita aos 437 m.
const sharedStart: Leg[] = [
    { bearing: 0, meters: 94 },
    { bearing: 270, meters: 343 },
];

// Cinco curvas: esquerda aos 94 m, direita aos 437 m, esquerda aos 1495 m, leve à direita aos 1520 m e esquerda
// aos 1550 m.
const fiveTurns: Leg[] = [
    ...sharedStart,
    { bearing: 0, meters: 1058 },
    { bearing: 270, meters: 25 },
    { bearing: 315, meters: 30 },
    { bearing: 225, meters: 16 },
];

const loop: Leg[] = [
    ...sharedStart,
    { bearing: 0, meters: 700 },
    { bearing: 90, meters: 1200 },
    { bearing: 180, meters: 600 },
    { bearing: 270, meters: 500 },
];

const comingBack: Leg[] = [
    { bearing: 180, meters: 300 },
    { bearing: 90, meters: 900 },
    { bearing: 0, meters: 1400 },
    { bearing: 90, meters: 600 },
    { bearing: 180, meters: 800 },
];

export function toGpx(points: LatLon[]): string {
    const trackPoints = points.map((point) => `<trkpt lat="${point.lat}" lon="${point.lon}"/>`).join("");

    return `<gpx><trk><trkseg>${trackPoints}</trkseg></trk></gpx>`;
}

export const fiveTurnsGpx = toGpx(walk(start, fiveTurns, stepMeters));
export const loopGpx = toGpx(walk(start, loop, stepMeters));
export const comingBackGpx = toGpx(walk(start, comingBack, stepMeters));
