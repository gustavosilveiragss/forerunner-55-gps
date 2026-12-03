import { parseGpxName } from "./gpx";
import { maxRouteNameLength } from "./slots";
import { replaceUnsafeCharacters, truncateCharacters } from "./text";

const gpxExtension = /\.gpx$/i;

function clean(text: string): string {
    return truncateCharacters(
        replaceUnsafeCharacters(text, " ").replace(/\s+/g, " ").trim(),
        maxRouteNameLength,
    ).trim();
}

export function suggestRouteName(gpxText: string, fileName: string): string {
    const fromTrack = clean(parseGpxName(gpxText) ?? "");

    return fromTrack.length > 0 ? fromTrack : clean(fileName.replace(gpxExtension, ""));
}
