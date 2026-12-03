import { base64ToBytes, bytesToBase64 } from "../../site/src/base64";
import { decodeRoute, maxRouteBytes, minimumLengthMeters } from "../../site/src/routeFormat";
import { maxRouteNameLength } from "../../site/src/slots";
import { buildPath, lengthMeters } from "../../site/src/path";
import { maxStreetNameLength } from "../../site/src/streets";
import { countCharacters, hasUnsafeCharacter } from "../../site/src/text";

// A rota em base64 chega a 10932 B e os nomes das ruas a cerca de 7 KB.
export const maxBodyBytes = 24576;

export class InvalidInput extends Error {}

export type RouteInput = {
    name: string;
    encoded: string;
    byteLength: number;
    lengthMeters: number;
    maneuverCount: number;
    streets: string[];
};
type ValidRoute = { bytes: Uint8Array; lengthMeters: number; maneuverCount: number };

function readName(value: unknown): string {
    const name = typeof value === "string" ? value.trim() : "";

    if (countCharacters(name) < 1 || countCharacters(name) > maxRouteNameLength || hasUnsafeCharacter(name)) {
        throw new InvalidInput(
            `name must have 1 to ${maxRouteNameLength} characters, without control or direction marks`,
        );
    }

    return name;
}

function readRoute(value: unknown): ValidRoute {
    if (typeof value !== "string") {
        throw new InvalidInput("field d is missing");
    }

    try {
        const bytes = base64ToBytes(value);

        if (bytes.length > maxRouteBytes) {
            throw new Error(`route above ${maxRouteBytes} bytes`);
        }

        const content = decodeRoute(bytes);
        const length = lengthMeters(buildPath(content.points));

        if (length < minimumLengthMeters) {
            throw new Error(`route with less than ${minimumLengthMeters} m`);
        }

        return { bytes, lengthMeters: Math.round(length), maneuverCount: content.maneuvers.length };
    } catch (error) {
        throw new InvalidInput(error instanceof Error ? error.message : "invalid route");
    }
}

const isStreetName = (value: unknown): value is string =>
    typeof value === "string" && countCharacters(value) <= maxStreetNameLength && !hasUnsafeCharacter(value);

// Um nome por curva, na ordem das curvas, vazio onde não há. Sem o campo, a rota fica sem nomes.
function readStreets(value: unknown, maneuverCount: number): string[] {
    if (value === undefined) {
        return [];
    }

    if (!Array.isArray(value) || value.length !== maneuverCount || !value.every(isStreetName)) {
        throw new InvalidInput(
            `streets must have ${maneuverCount} texts of up to ${maxStreetNameLength} characters, no control marks`,
        );
    }

    return value;
}

export function parseRouteInput(body: unknown): RouteInput {
    if (typeof body !== "object" || body === null) {
        throw new InvalidInput("body must be a json object");
    }

    const fields = body as Record<string, unknown>;
    const { bytes, lengthMeters: meters, maneuverCount } = readRoute(fields["d"]);

    return {
        name: readName(fields["name"]),
        encoded: bytesToBase64(bytes),
        byteLength: bytes.length,
        lengthMeters: meters,
        maneuverCount,
        streets: readStreets(fields["streets"], maneuverCount),
    };
}
