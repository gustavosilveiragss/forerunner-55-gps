import { t } from "./i18n";
import type { LatLon } from "./geo";
import { buildPath, pointAlong } from "./path";
import type { RouteContent } from "./routeFormat";
import { countCharacters, replaceUnsafeCharacters, truncateCharacters } from "./text";

export const maxStreetNameLength = 24;
// Até onde o servidor de mapas procura uma via a partir de cada ponto.
export const snapRadiusMeters = 25;

const sampleAfterManeuverMeters = 15;
const coordinateDigits = 6;
const unnamedWay = "-";

// O tipo da via encurta sempre, porque a tela do relógio mostra poucas letras: "Avenida Sete" vira "Av. Sete".
const typeAbbreviations = new Map([
    ["Avenida", "Av."],
    ["Rua", "R."],
    ["Travessa", "Tv."],
    ["Alameda", "Al."],
    ["Rodovia", "Rod."],
    ["Estrada", "Est."],
    ["Praça", "Pç."],
]);

export function cleanStreetName(raw: string): string {
    const text = replaceUnsafeCharacters(raw, " ").replace(/\s+/g, " ").trim();
    const [first = "", ...rest] = text.split(" ");
    const abbreviated = [typeAbbreviations.get(first) ?? first, ...rest].join(" ");

    return countCharacters(abbreviated) <= maxStreetNameLength
        ? abbreviated
        : truncateCharacters(abbreviated, maxStreetNameLength).trim();
}

// Seis casas (cerca de 10 cm) bastam e mantêm o corpo do pedido ao Worker pequeno com 255 curvas.
function roundedPoint(point: LatLon): LatLon {
    const scale = 10 ** coordinateDigits;

    return { lat: Math.round(point.lat * scale) / scale, lon: Math.round(point.lon * scale) / scale };
}

// O ponto logo depois de cada curva, onde o ciclista já está na rua em que entrou.
export function streetSamples(route: RouteContent): LatLon[] {
    const path = buildPath(route.points);

    return route.maneuvers.map(({ pointIndex }) =>
        roundedPoint(pointAlong(path, (path.cumulativeMeters[pointIndex] ?? 0) + sampleAfterManeuverMeters)),
    );
}

function nameOf(entry: unknown): string {
    const name = (entry as { name?: unknown } | null)?.name;

    return typeof name === "string" && name.trim() !== unnamedWay ? cleanStreetName(name) : "";
}

// Um nome por ponto, na ordem do pedido. O snap do OpenRouteService devolve null onde não achou via a até
// snapRadiusMeters e um nome vazio ou "-" onde a via não tem nome: nos dois casos o nome fica vazio.
export function namesFromSnap(body: unknown, count: number): string[] {
    const locations = (body as { locations?: unknown } | null)?.locations;

    if (!Array.isArray(locations) || locations.length !== count) {
        throw new Error(t("errorUnexpectedMapResponse"));
    }

    return locations.map(nameOf);
}
