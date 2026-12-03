import { bearingDegrees, signedTurnDegrees } from "./geo";
import { lengthMeters, pointAlong, type Path } from "./path";

export type ManeuverKind = "slightLeft" | "left" | "sharpLeft" | "slightRight" | "right" | "sharpRight" | "uTurn";
export type Maneuver = { pointIndex: number; kind: ManeuverKind };
export type DetectedManeuver = Maneuver & { turnDegrees: number; distanceMeters: number };

const lookWindowMeters = 30;
const minimumSideMeters = 8;
const sampleStepMeters = 5;
const minimumTurnDegrees = 30;
const normalTurnDegrees = 60;
const sharpTurnDegrees = 135;
const uTurnDegrees = 160;
const prominenceDegrees = 15;

type Sample = { meters: number; turnDegrees: number };

export function classifyTurn(turnDegrees: number): ManeuverKind | null {
    const size = Math.abs(turnDegrees);
    const isLeft = turnDegrees < 0;

    if (size < minimumTurnDegrees) {
        return null;
    }

    if (size >= uTurnDegrees) {
        return "uTurn";
    }

    if (size >= sharpTurnDegrees) {
        return isLeft ? "sharpLeft" : "sharpRight";
    }

    if (size >= normalTurnDegrees) {
        return isLeft ? "left" : "right";
    }

    return isLeft ? "slightLeft" : "slightRight";
}

function turnAt(path: Path, meters: number): number {
    const before = Math.min(lookWindowMeters, meters);
    const after = Math.min(lookWindowMeters, lengthMeters(path) - meters);
    const here = pointAlong(path, meters);
    const incoming = bearingDegrees(pointAlong(path, meters - before), here);
    const outgoing = bearingDegrees(here, pointAlong(path, meters + after));

    return signedTurnDegrees(incoming, outgoing);
}

// Mede em passos fixos e nos vértices, para o resultado não depender de quantos pontos a trilha tem.
function sampleTurns(path: Path): Sample[] {
    const last = lengthMeters(path) - minimumSideMeters;
    const grid = Array.from(
        { length: Math.max(0, Math.floor((last - minimumSideMeters) / sampleStepMeters) + 1) },
        (_, step) => {
            return minimumSideMeters + step * sampleStepMeters;
        },
    );
    const vertices = path.cumulativeMeters.filter((meters) => meters >= minimumSideMeters && meters <= last);
    const positions = [...new Set([...grid, ...vertices])].sort((first, second) => first - second);

    return positions.map((meters) => ({ meters, turnDegrees: turnAt(path, meters) }));
}

function sharpEnough(sample: Sample): boolean {
    return Math.abs(sample.turnDegrees) >= minimumTurnDegrees;
}

function continuesRun(run: Sample[], next: Sample): boolean {
    const previous = run[run.length - 1];

    return previous !== undefined && Math.sign(previous.turnDegrees) === Math.sign(next.turnDegrees);
}

function splitIntoRuns(samples: Sample[]): Sample[][] {
    const runs: Sample[][] = [];
    let current: Sample[] = [];

    for (const sample of samples) {
        if (sharpEnough(sample) && continuesRun(current, sample)) {
            current.push(sample);
        } else {
            current = sharpEnough(sample) ? [sample] : [];
        }

        if (current.length === 1) {
            runs.push(current);
        }
    }

    return runs;
}

// Dois picos só contam separados se o vale entre eles cai pelo menos `prominenceDegrees`.
function peaksOfRun(run: Sample[]): Sample[] {
    const peaks: Sample[] = [];
    let peak = run[0];
    let valley = Math.abs(run[0]?.turnDegrees ?? 0);

    for (const sample of run) {
        const size = Math.abs(sample.turnDegrees);
        const peakSize = Math.abs(peak?.turnDegrees ?? 0);

        if (peak !== undefined && size - valley >= prominenceDegrees && peakSize - valley >= prominenceDegrees) {
            peaks.push(peak);
            peak = sample;
            valley = size;
        } else if (size > peakSize) {
            peak = sample;
            valley = size;
        }

        valley = Math.min(valley, size);
    }

    return peak === undefined ? peaks : [...peaks, peak];
}

function nearestInteriorVertex(path: Path, meters: number): number {
    const interior = path.cumulativeMeters.map((vertexMeters, index) => ({
        index,
        gap: Math.abs(vertexMeters - meters),
    }));
    const closest = interior.slice(1, -1).reduce((best, next) => (next.gap < best.gap ? next : best));

    return closest.index;
}

function maneuverAt(path: Path, peak: Sample): DetectedManeuver | null {
    const kind = classifyTurn(peak.turnDegrees);
    const pointIndex = nearestInteriorVertex(path, peak.meters);
    const distanceMeters = path.cumulativeMeters[pointIndex] ?? 0;
    const farEnoughFromStart = distanceMeters >= minimumSideMeters;
    const farEnoughFromEnd = distanceMeters <= lengthMeters(path) - minimumSideMeters;

    return kind !== null && farEnoughFromStart && farEnoughFromEnd
        ? { pointIndex, kind, turnDegrees: peak.turnDegrees, distanceMeters }
        : null;
}

function isStronger(candidate: DetectedManeuver, known: DetectedManeuver | undefined): boolean {
    return known === undefined || Math.abs(candidate.turnDegrees) > Math.abs(known.turnDegrees);
}

export function detectManeuvers(path: Path): DetectedManeuver[] {
    if (path.points.length < 3) {
        return [];
    }

    const strongestByVertex = new Map<number, DetectedManeuver>();

    for (const peak of splitIntoRuns(sampleTurns(path)).flatMap(peaksOfRun)) {
        const maneuver = maneuverAt(path, peak);

        if (maneuver !== null && isStronger(maneuver, strongestByVertex.get(maneuver.pointIndex))) {
            strongestByVertex.set(maneuver.pointIndex, maneuver);
        }
    }

    return [...strongestByVertex.values()].sort((first, second) => first.pointIndex - second.pointIndex);
}
