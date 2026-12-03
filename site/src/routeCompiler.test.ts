import { describe, expect, it } from "vitest";
import { distanceToSegment, localMetersProjector, quantizePoint } from "./geo";
import { parseGpx } from "./gpx";
import { buildPath, lengthMeters } from "./path";
import { compileRoute, simplifyToleranceMeters } from "./routeCompiler";
import { decodeRoute, maxRouteBytes } from "./routeFormat";
import { comingBackGpx, fiveTurnsGpx, loopGpx, toGpx } from "./testRoutes";
import { walk } from "./walk";

const fixtures = { "cinco curvas": fiveTurnsGpx, "com laço": loopGpx, "de volta": comingBackGpx };
const lengthTolerance = 0.01;
const epsilonMeters = 0.5;
const origin = { lat: -20.04, lon: -45.28 };

function distanceToPolyline(point: { x: number; y: number }, polyline: { x: number; y: number }[]): number {
    return Math.min(...polyline.slice(1).map((end, index) => distanceToSegment(point, polyline[index] ?? end, end)));
}

describe("compileRoute com trajetos densos", () => {
    it.each(Object.entries(fixtures))("%s cabe no orcamento e decodifica igual", (_, gpx) => {
        const route = compileRoute(gpx);

        expect(route.bytes.length).toBeLessThan(maxRouteBytes);
        expect(decodeRoute(route.bytes)).toEqual({
            points: route.points,
            maneuvers: route.maneuvers.map(({ pointIndex, kind }) => ({ pointIndex, kind })),
        });
    });

    it.each(Object.entries(fixtures))("%s mantem o comprimento e as pontas do original", (_, gpx) => {
        const original = parseGpx(gpx).map(quantizePoint);
        const route = compileRoute(gpx);
        const originalLength = lengthMeters(buildPath(original));

        expect(Math.abs(route.lengthMeters - originalLength) / originalLength).toBeLessThan(lengthTolerance);
        expect(route.points.length).toBeLessThan(original.length);
        expect(route.points[0]).toEqual(original[0]);
        expect(route.points[route.points.length - 1]).toEqual(original[original.length - 1]);
    });

    it.each(Object.entries(fixtures))("%s nunca se afasta do original mais que a tolerancia", (_, gpx) => {
        const original = parseGpx(gpx).map(quantizePoint);
        const route = compileRoute(gpx);
        const project = localMetersProjector(original);
        const kept = route.points.map(project);
        const worst = Math.max(...original.map((point) => distanceToPolyline(project(point), kept)));

        expect(worst).toBeLessThanOrEqual(simplifyToleranceMeters + epsilonMeters);
    });

    it("acha as cinco curvas da rota de cinco curvas", () => {
        const maneuvers = compileRoute(fiveTurnsGpx).maneuvers;
        const expected = [
            { kind: "left", distanceMeters: 94 },
            { kind: "right", distanceMeters: 437 },
            { kind: "left", distanceMeters: 1495 },
            { kind: "slightRight", distanceMeters: 1520 },
            { kind: "left", distanceMeters: 1550 },
        ];

        expect(maneuvers.map((maneuver) => maneuver.kind)).toEqual(expected.map((entry) => entry.kind));
        maneuvers.forEach((maneuver, index) => {
            expect(Math.abs(maneuver.distanceMeters - (expected[index]?.distanceMeters ?? 0))).toBeLessThan(3);
        });
    });

    it("acha as mesmas duas primeiras manobras nas duas rotas que saem pela mesma rua", () => {
        const towardsFirst = compileRoute(fiveTurnsGpx).maneuvers.slice(0, 2);
        const towardsSecond = compileRoute(loopGpx).maneuvers.slice(0, 2);

        expect(towardsFirst.map((maneuver) => maneuver.kind)).toEqual(["left", "right"]);
        expect(towardsSecond.map((maneuver) => maneuver.kind)).toEqual(["left", "right"]);
        towardsFirst.forEach((maneuver, index) => {
            expect(Math.abs(maneuver.distanceMeters - (towardsSecond[index]?.distanceMeters ?? 0))).toBeLessThan(5);
        });
    });
});

describe("compileRoute", () => {
    it("divide trecho reto de varios quilometros para caber no formato", () => {
        const route = compileRoute(
            toGpx(
                walk(
                    origin,
                    [
                        { bearing: 0, meters: 1000 },
                        { bearing: 90, meters: 12000 },
                    ],
                    1000,
                ),
            ),
        );

        expect(decodeRoute(route.bytes).points).toEqual(route.points);
        expect(route.lengthMeters).toBeGreaterThan(12900);
    });

    it("preserva a volta de uma rota de ida e volta que termina perto da origem", () => {
        const route = compileRoute(
            toGpx(
                walk(
                    origin,
                    [
                        { bearing: 0, meters: 2000 },
                        { bearing: 180, meters: 1990 },
                    ],
                    5,
                ),
            ),
        );

        expect(route.lengthMeters).toBeGreaterThan(3900);
        expect(route.maneuvers.map((maneuver) => maneuver.kind)).toEqual(["uTurn"]);
    });
});

describe("compileRoute, entradas invalidas", () => {
    it("recusa trilha parada ou com tremor menor que o minimo de deslocamento", () => {
        const jitter = Array.from({ length: 20 }, (_, index) => ({
            lat: origin.lat + (index % 2) * 0.000005,
            lon: origin.lon,
        }));

        expect(() => compileRoute(toGpx([origin, origin, origin]))).toThrow(/less than 100 m/);
        expect(() => compileRoute(toGpx(jitter))).toThrow(/less than 100 m/);
    });

    it("recusa rota que cruza o antimeridiano com mensagem clara", () => {
        const crossing = [
            { lat: 0, lon: 179.999 },
            { lat: 0, lon: -179.999 },
            { lat: 0.001, lon: 179.99 },
        ];

        expect(() => compileRoute(toGpx(crossing))).toThrow(/antimeridian/);
    });

    it("recusa rota acima do orcamento de bytes", () => {
        const gentleZigzag = walk(
            origin,
            Array.from({ length: 2200 }, (_, i) => ({ bearing: i % 2 === 0 ? 20 : 40, meters: 60 })),
            60,
        );

        expect(() => compileRoute(toGpx(gentleZigzag))).toThrow(/above the limit of 8192/);
    });

    it("recusa rota com curvas demais para o relógio ler de uma vez", () => {
        const zigzag = walk(
            origin,
            Array.from({ length: 400 }, (_, i) => ({ bearing: i % 2 === 0 ? 20 : 80, meters: 40 })),
            40,
        );

        expect(() => compileRoute(toGpx(zigzag))).toThrow(/turns, above the limit of 255/);
    });

    it("recusa trilha que exigiria mais pontos que o formato sem montar a lista", () => {
        const wild = Array.from({ length: 800 }, (_, index) => ({
            lat: index % 2 === 0 ? 80 : -80,
            lon: (index * 7) % 170,
        }));

        expect(() => compileRoute(toGpx(wild))).toThrow(/above the limit of 65535/);
    });
});
