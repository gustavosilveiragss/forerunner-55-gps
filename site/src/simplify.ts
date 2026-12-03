import { distanceToSegment, localMetersProjector, type LatLon, type LocalPoint } from "./geo";

function farthestFromChord(
    local: LocalPoint[],
    startIndex: number,
    endIndex: number,
): { index: number; offset: number } {
    const start = local[startIndex];
    const end = local[endIndex];
    let farthest = { index: startIndex, offset: 0 };

    for (let index = startIndex + 1; index < endIndex; index++) {
        const point = local[index];
        const offset = start && end && point ? distanceToSegment(point, start, end) : 0;
        farthest = offset > farthest.offset ? { index, offset } : farthest;
    }

    return farthest;
}

export function simplifyPath(points: LatLon[], toleranceMeters: number): LatLon[] {
    if (points.length < 3) {
        return points.slice();
    }

    const local = points.map(localMetersProjector(points));
    const kept = new Set<number>([0, points.length - 1]);
    const pending: Array<[number, number]> = [[0, points.length - 1]];

    for (let range = pending.pop(); range !== undefined; range = pending.pop()) {
        const farthest = farthestFromChord(local, range[0], range[1]);

        if (farthest.offset > toleranceMeters) {
            kept.add(farthest.index);
            pending.push([range[0], farthest.index], [farthest.index, range[1]]);
        }
    }

    return points.filter((_, index) => kept.has(index));
}
