import { localMetersProjector, metersPerDegree, type LatLon } from "./geo";

export type Leg = { bearing: number; meters: number };

// Gera pontos andando pernas retas a partir de uma origem, para montar trajetos sintéticos nos testes.
export function walk(origin: LatLon, legs: Leg[], stepMeters: number): LatLon[] {
    const project = localMetersProjector([origin]);
    const lonScale = project({ lat: origin.lat, lon: origin.lon + 1 }).x / metersPerDegree;
    const points = [origin];

    for (const leg of legs) {
        const radians = (leg.bearing * Math.PI) / 180;
        const steps = Math.max(1, Math.round(leg.meters / stepMeters));

        for (let step = 1; step <= steps; step++) {
            const last = points[points.length - 1] ?? origin;
            const meters = leg.meters / steps;

            points.push({
                lat: last.lat + (Math.cos(radians) * meters) / metersPerDegree,
                lon: last.lon + (Math.sin(radians) * meters) / (metersPerDegree * lonScale),
            });
        }
    }

    return points;
}
