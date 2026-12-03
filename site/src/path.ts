import { distanceMeters, type LatLon } from "./geo";

export type Path = { points: LatLon[]; cumulativeMeters: number[] };

export function buildPath(points: LatLon[]): Path {
    const cumulativeMeters = points.reduce<number[]>((totals, point, index) => {
        const previous = points[index - 1];
        const previousTotal = totals[index - 1] ?? 0;
        totals.push(previous === undefined ? 0 : previousTotal + distanceMeters(previous, point));

        return totals;
    }, []);

    return { points, cumulativeMeters };
}

export function lengthMeters(path: Path): number {
    return path.cumulativeMeters[path.cumulativeMeters.length - 1] ?? 0;
}

function segmentIndexAt(cumulativeMeters: number[], meters: number): number {
    let low = 0;
    let high = cumulativeMeters.length - 2;

    while (low < high) {
        const middle = Math.ceil((low + high) / 2);

        if ((cumulativeMeters[middle] ?? 0) <= meters) {
            low = middle;
        } else {
            high = middle - 1;
        }
    }

    return low;
}

export function pointAlong(path: Path, meters: number): LatLon {
    const clamped = Math.min(Math.max(meters, 0), lengthMeters(path));
    const index = segmentIndexAt(path.cumulativeMeters, clamped);
    const start = path.points[index];
    const end = path.points[index + 1];

    if (start === undefined || end === undefined) {
        return path.points[0] ?? { lat: 0, lon: 0 };
    }

    const startMeters = path.cumulativeMeters[index] ?? 0;
    const segmentMeters = (path.cumulativeMeters[index + 1] ?? startMeters) - startMeters;
    const fraction = segmentMeters === 0 ? 0 : (clamped - startMeters) / segmentMeters;

    return { lat: start.lat + (end.lat - start.lat) * fraction, lon: start.lon + (end.lon - start.lon) * fraction };
}
