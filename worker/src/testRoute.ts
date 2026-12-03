import { bytesToBase64 } from "../../site/src/base64";
import { encodeRoute, type RouteContent } from "../../site/src/routeFormat";

const points = [
    { lat: -20.0386, lon: -45.27822 },
    { lat: -20.0396, lon: -45.27822 },
    { lat: -20.0396, lon: -45.27522 },
    { lat: -20.0406, lon: -45.27522 },
];

export function routeBase64(content: RouteContent): string {
    return bytesToBase64(encodeRoute(content));
}

const stepMicroDegrees = 1000;
const maxSizePointCount = 2045;
const origin = { lat: -20.0, lon: -45.3 };

export const shortRouteBase64 = routeBase64({
    points: [origin, { lat: origin.lat - 0.0005, lon: origin.lon }],
    maneuvers: [],
});

// 13 B fixos + 4 B por trecho + 3 B por manobra: 2045 pontos e uma manobra fecham exatos 8192 B.
export const maxSizeRoute: RouteContent = {
    points: Array.from({ length: maxSizePointCount }, (_, index) => ({
        lat: origin.lat - (index * stepMicroDegrees) / 1e6,
        lon: origin.lon,
    })),
    maneuvers: [{ pointIndex: 1, kind: "left" }],
};

export const sampleRouteBytes = encodeRoute({ points, maneuvers: [{ pointIndex: 1, kind: "left" }] });
export const sampleRouteBase64 = bytesToBase64(sampleRouteBytes);
