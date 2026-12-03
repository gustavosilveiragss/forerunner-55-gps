import type { LatLon } from "../../site/src/geo";
import { maxManeuvers } from "../../site/src/routeFormat";
import { namesFromSnap, snapRadiusMeters } from "../../site/src/streets";
import { readJsonBody } from "./body";
import { json, methodNotAllowed, problem } from "./responses";

// Perfil de bicicleta: as rotas do usuário são de ciclismo e o snap cai na mesma via que a rota usou.
const snapUrl = "https://api.heigit.org/openrouteservice/v2/snap/cycling-regular/json";
const requestTimeoutMilliseconds = 12000;
const maxRequestBytes = 16384;
const maxLatitude = 90;
const maxLongitude = 180;

function isCoordinate(value: unknown): value is LatLon {
    const point = value as Partial<LatLon> | null;
    const { lat, lon } = point ?? {};

    return (
        typeof lat === "number" &&
        typeof lon === "number" &&
        Math.abs(lat) <= maxLatitude &&
        Math.abs(lon) <= maxLongitude
    );
}

function readPoints(value: unknown): LatLon[] | null {
    const points = (value as { points?: unknown } | null)?.points;
    const valid = Array.isArray(points) && points.length >= 1 && points.length <= maxManeuvers;

    return valid && points.every(isCoordinate) ? points.map(({ lat, lon }) => ({ lat, lon })) : null;
}

// O Worker monta o pedido a partir de coordenadas validadas e devolve só os nomes, para não virar repassador aberto
// da chave do OpenRouteService.
async function askSnap(points: LatLon[], apiKey: string): Promise<string[] | null> {
    try {
        const upstream = await fetch(snapUrl, {
            method: "POST",
            headers: { Authorization: apiKey, "Content-Type": "application/json", Accept: "application/json" },
            body: JSON.stringify({ locations: points.map(({ lat, lon }) => [lon, lat]), radius: snapRadiusMeters }),
            signal: AbortSignal.timeout(requestTimeoutMilliseconds),
        });

        return upstream.ok ? namesFromSnap(await upstream.json(), points.length) : null;
    } catch {
        return null;
    }
}

export async function handleStreets(request: Request, apiKey: string | undefined): Promise<Response> {
    if (request.method !== "POST") {
        return methodNotAllowed("POST");
    }

    if (apiKey === undefined || apiKey === "") {
        return problem("street names are not configured on the server", 503);
    }

    const body = await readJsonBody(request, maxRequestBytes, false);

    if (!body.ok) {
        return body.response;
    }

    const points = readPoints(body.value);

    if (points === null) {
        return problem(`points deve ter de 1 a ${maxManeuvers} coordenadas validas`, 400);
    }

    const names = await askSnap(points, apiKey);

    return names === null ? problem("map server unavailable, try again", 502) : json({ names });
}
