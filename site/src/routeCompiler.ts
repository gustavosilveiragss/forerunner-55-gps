import { t } from "./i18n";
import { quantizePoint, toMicroDegrees, type LatLon } from "./geo";
import { parseGpx } from "./gpx";
import { detectManeuvers, type DetectedManeuver } from "./maneuvers";
import { buildPath, lengthMeters } from "./path";
import {
    encodeRoute,
    maxLegMicroDegrees,
    maxManeuvers,
    maxRouteBytes,
    maxRoutePoints,
    minimumLengthMeters,
} from "./routeFormat";
import { simplifyPath } from "./simplify";

export const simplifyToleranceMeters = 3;

const halfTurnLongitude = 180;

export type CompiledRoute = {
    bytes: Uint8Array;
    points: LatLon[];
    maneuvers: DetectedManeuver[];
    lengthMeters: number;
};

function dropRepeats(points: LatLon[]): LatLon[] {
    return points.filter((point, index) => {
        const previous = points[index - 1];

        return previous === undefined || previous.lat !== point.lat || previous.lon !== point.lon;
    });
}

function assertNoAntimeridianCrossing(points: LatLon[]): void {
    const crosses = points.some((point, index) => {
        const previous = points[index - 1];

        return previous !== undefined && Math.abs(point.lon - previous.lon) > halfTurnLongitude;
    });

    if (crosses) {
        throw new Error(t("errorAntimeridian"));
    }
}

function legPartCounts(points: LatLon[]): number[] {
    return points.slice(1).map((point, index) => {
        const previous = points[index];

        if (previous === undefined) {
            return 1;
        }

        const deltaLat = Math.abs(toMicroDegrees(point.lat) - toMicroDegrees(previous.lat));
        const deltaLon = Math.abs(toMicroDegrees(point.lon) - toMicroDegrees(previous.lon));

        return Math.max(1, Math.ceil(Math.max(deltaLat, deltaLon) / maxLegMicroDegrees));
    });
}

function splitLongLegs(points: LatLon[]): LatLon[] {
    const partCounts = legPartCounts(points);
    const totalPoints = partCounts.reduce((sum, count) => sum + count, 1);

    if (totalPoints > maxRoutePoints) {
        throw new Error(t("errorTooManyPoints", { points: totalPoints, limit: maxRoutePoints }));
    }

    return points.flatMap((point, index) => {
        const previous = points[index - 1];
        const parts = partCounts[index - 1] ?? 1;

        if (previous === undefined) {
            return [point];
        }

        const inserted = Array.from({ length: parts - 1 }, (_, step) => {
            const fraction = (step + 1) / parts;

            return quantizePoint({
                lat: previous.lat + (point.lat - previous.lat) * fraction,
                lon: previous.lon + (point.lon - previous.lon) * fraction,
            });
        });

        return [...inserted, point];
    });
}

export function compileRoute(gpxText: string): CompiledRoute {
    const distinct = dropRepeats(parseGpx(gpxText).map(quantizePoint));
    assertNoAntimeridianCrossing(distinct);

    const points = splitLongLegs(simplifyPath(distinct, simplifyToleranceMeters));
    const path = buildPath(points);

    if (lengthMeters(path) < minimumLengthMeters) {
        throw new Error(t("errorTooShort", { meters: minimumLengthMeters }));
    }

    const maneuvers = detectManeuvers(path);

    if (maneuvers.length > maxManeuvers) {
        throw new Error(t("errorTooManyTurns", { turns: maneuvers.length, limit: maxManeuvers }));
    }

    const bytes = encodeRoute({ points, maneuvers });

    if (bytes.length > maxRouteBytes) {
        throw new Error(t("errorTooManyBytes", { bytes: bytes.length, limit: maxRouteBytes }));
    }

    return { bytes, points, maneuvers, lengthMeters: lengthMeters(path) };
}
