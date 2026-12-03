import { t } from "./i18n";
import { fromMicroDegrees, toMicroDegrees, type LatLon } from "./geo";
import type { Maneuver, ManeuverKind } from "./maneuvers";

export const routeFormatVersion = 1;
export const maxLegMicroDegrees = 30000;
export const maxRoutePoints = 65535;
// O Storage do relógio gravou 8 KB por valor nas medições. 16 KB não foi medido.
export const maxRouteBytes = 8192;
export const minimumLengthMeters = 100;

const versionOffset = 0;
const pointCountOffset = 1;
const originLatOffset = 3;
const originLonOffset = 7;
const headerBytes = 11;
const pointBytes = 4;
const deltaBytes = 2;
const countBytes = 2;
const maneuverBytes = 3;
const kindOffset = 2;
// Limita o trabalho do relógio ao validar e ler as manobras num único passo.
export const maxManeuvers = 255;
const minimumRoutePoints = 2;
const maxLatitude = 90;
const maxLongitude = 180;

const kindCodes: Record<ManeuverKind, number> = {
    slightLeft: 1,
    left: 2,
    sharpLeft: 3,
    slightRight: 4,
    right: 5,
    sharpRight: 6,
    uTurn: 7,
};

export type RouteContent = { points: LatLon[]; maneuvers: Maneuver[] };

function validate({ points, maneuvers }: RouteContent): void {
    if (points.length < minimumRoutePoints || points.length > maxRoutePoints || maneuvers.length > maxManeuvers) {
        throw new Error(t("errorFormatSize", { points: points.length, turns: maneuvers.length }));
    }

    if (points.some((point) => Math.abs(point.lat) > maxLatitude || Math.abs(point.lon) > maxLongitude)) {
        throw new Error(t("errorFormatCoordinate"));
    }

    const insideRoute = maneuvers.every(({ pointIndex }) => pointIndex >= 1 && pointIndex <= points.length - 2);
    const ascending = maneuvers.every(({ pointIndex }, index) => pointIndex > (maneuvers[index - 1]?.pointIndex ?? 0));

    if (!insideRoute || !ascending) {
        throw new Error(t("errorFormatManeuvers"));
    }
}

function writePoints(view: DataView, points: LatLon[]): number {
    const [first, ...rest] = points;
    let previous = { lat: toMicroDegrees(first?.lat ?? 0), lon: toMicroDegrees(first?.lon ?? 0) };
    let offset = headerBytes;

    view.setInt32(originLatOffset, previous.lat, true);
    view.setInt32(originLonOffset, previous.lon, true);

    for (const point of rest) {
        const next = { lat: toMicroDegrees(point.lat), lon: toMicroDegrees(point.lon) };
        const deltaLat = next.lat - previous.lat;
        const deltaLon = next.lon - previous.lon;

        if (Math.abs(deltaLat) > maxLegMicroDegrees || Math.abs(deltaLon) > maxLegMicroDegrees) {
            throw new Error(t("errorFormatLongLeg"));
        }

        view.setInt16(offset, deltaLat, true);
        view.setInt16(offset + deltaBytes, deltaLon, true);
        previous = next;
        offset += pointBytes;
    }

    return offset;
}

export function encodeRoute(content: RouteContent): Uint8Array {
    validate(content);

    const { points, maneuvers } = content;
    const size = headerBytes + (points.length - 1) * pointBytes + countBytes + maneuvers.length * maneuverBytes;
    const bytes = new Uint8Array(size);
    const view = new DataView(bytes.buffer);

    view.setUint8(versionOffset, routeFormatVersion);
    view.setUint16(pointCountOffset, points.length, true);

    let offset = writePoints(view, points);
    view.setUint16(offset, maneuvers.length, true);
    offset += countBytes;

    for (const maneuver of maneuvers) {
        view.setUint16(offset, maneuver.pointIndex, true);
        view.setUint8(offset + kindOffset, kindCodes[maneuver.kind]);
        offset += maneuverBytes;
    }

    return bytes;
}

function kindFromCode(code: number): ManeuverKind {
    const entry = Object.entries(kindCodes).find(([, value]) => value === code);

    if (entry === undefined) {
        throw new Error(`unknown maneuver code: ${code}`);
    }

    return entry[0] as ManeuverKind;
}

function readPoints(view: DataView, pointCount: number): LatLon[] {
    let lat = view.getInt32(originLatOffset, true);
    let lon = view.getInt32(originLonOffset, true);
    const points = [{ lat: fromMicroDegrees(lat), lon: fromMicroDegrees(lon) }];

    for (let index = 1; index < pointCount; index++) {
        const offset = headerBytes + (index - 1) * pointBytes;
        lat += view.getInt16(offset, true);
        lon += view.getInt16(offset + deltaBytes, true);
        points.push({ lat: fromMicroDegrees(lat), lon: fromMicroDegrees(lon) });
    }

    return points;
}

function readManeuvers(view: DataView, firstOffset: number, count: number): Maneuver[] {
    return Array.from({ length: count }, (_, index) => {
        const offset = firstOffset + index * maneuverBytes;

        return { pointIndex: view.getUint16(offset, true), kind: kindFromCode(view.getUint8(offset + kindOffset)) };
    });
}

export function decodeRoute(bytes: Uint8Array): RouteContent {
    const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);

    if (bytes.length < headerBytes || view.getUint8(versionOffset) !== routeFormatVersion) {
        throw new Error("route with an invalid header or version");
    }

    const pointCount = view.getUint16(pointCountOffset, true);
    const maneuversOffset = headerBytes + (pointCount - 1) * pointBytes;

    if (pointCount < minimumRoutePoints || bytes.length < maneuversOffset + countBytes) {
        throw new Error("route truncated or with fewer than 2 points");
    }

    const maneuverCount = view.getUint16(maneuversOffset, true);
    const expectedBytes = maneuversOffset + countBytes + maneuverCount * maneuverBytes;

    if (bytes.length !== expectedBytes) {
        throw new Error("route with an inconsistent size");
    }

    const content = {
        points: readPoints(view, pointCount),
        maneuvers: readManeuvers(view, maneuversOffset + countBytes, maneuverCount),
    };
    validate(content);

    return content;
}
