import { t } from "./i18n";
import type { LatLon } from "./geo";

const minimumPoints = 2;
const maxLatitude = 90;
const maxLongitude = 180;
const commentPattern = /<!--[\s\S]*?-->/g;
const trackPointPattern = /<trkpt\b([^>]*)>/g;
const routePointPattern = /<rtept\b([^>]*)>/g;
const latitudePattern = /(?:^|\s)lat\s*=\s*(?:"([^"]*)"|'([^']*)')/;
const longitudePattern = /(?:^|\s)lon\s*=\s*(?:"([^"]*)"|'([^']*)')/;
const decimalPattern = /^[+-]?\d+(?:\.\d+)?$/;

function readCoordinate(attributes: string, pattern: RegExp): number {
    const match = pattern.exec(attributes);
    const text = match?.[1] ?? match?.[2] ?? "";

    return decimalPattern.test(text) ? Number(text) : Number.NaN;
}

function collectPoints(text: string, tagPattern: RegExp): LatLon[] {
    return Array.from(text.matchAll(tagPattern), (match) => ({
        lat: readCoordinate(match[1] ?? "", latitudePattern),
        lon: readCoordinate(match[1] ?? "", longitudePattern),
    }));
}

function isValid(point: LatLon): boolean {
    return Math.abs(point.lat) <= maxLatitude && Math.abs(point.lon) <= maxLongitude;
}

export function parseGpx(text: string): LatLon[] {
    const content = text.replace(commentPattern, "");
    const trackPoints = collectPoints(content, trackPointPattern);
    const points = trackPoints.length > 0 ? trackPoints : collectPoints(content, routePointPattern);

    if (!points.every(isValid)) {
        throw new Error(t("errorGpxCoordinate"));
    }

    if (points.length < minimumPoints) {
        throw new Error(t("errorGpxNoTrack"));
    }

    return points;
}

const xmlEntities: Record<string, string> = { lt: "<", gt: ">", quot: '"', apos: "'", amp: "&" };
const entityPattern = /&(?:(lt|gt|quot|apos|amp)|#(\d{1,7})|#x([0-9a-fA-F]{1,6}));/g;
const cdataPattern = /<!\[CDATA\[([\s\S]*?)\]\]>/g;
const maxCodePoint = 0x10ffff;
const trackNamePattern = /<name>([\s\S]*?)<\/name>/;

function decodeEntities(text: string): string {
    return text.replace(entityPattern, (entity, named?: string, decimal?: string, hex?: string) => {
        const code = decimal === undefined ? (hex === undefined ? Number.NaN : parseInt(hex, 16)) : Number(decimal);

        if (named !== undefined) {
            return xmlEntities[named] ?? entity;
        }

        return Number.isInteger(code) && code > 0 && code <= maxCodePoint ? String.fromCodePoint(code) : entity;
    });
}

// O nome da trilha vem antes do primeiro trkseg. Depois dele, <name> pertence a pontos.
export function parseGpxName(text: string): string | null {
    const content = text.replace(commentPattern, "");
    const trackStart = content.search(/<trk\b/);

    if (trackStart < 0) {
        return null;
    }

    const segmentStart = content.indexOf("<trkseg", trackStart);
    const header = content.slice(trackStart, segmentStart < 0 ? undefined : segmentStart);
    const name = trackNamePattern.exec(header)?.[1];

    return name === undefined ? null : decodeEntities(name.replace(cdataPattern, "$1"));
}
