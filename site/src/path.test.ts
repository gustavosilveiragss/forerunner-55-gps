import { describe, expect, it } from "vitest";
import { metersPerDegree } from "./geo";
import { buildPath, lengthMeters, pointAlong } from "./path";
import { walk } from "./walk";

const origin = { lat: -20.04, lon: -45.28 };

describe("path", () => {
    const path = buildPath(
        walk(
            origin,
            [
                { bearing: 0, meters: 100 },
                { bearing: 90, meters: 100 },
            ],
            50,
        ),
    );

    it("acumula a distancia pelos pontos", () => {
        expect(path.cumulativeMeters[0]).toBe(0);
        expect(lengthMeters(path)).toBeCloseTo(200, 0);
    });

    it("interpola dentro de um trecho", () => {
        const middle = pointAlong(path, 25);
        expect(middle.lat - origin.lat).toBeCloseTo(25 / metersPerDegree, 9);
        expect(middle.lon).toBeCloseTo(origin.lon, 9);
    });

    it("limita distancias fora do trajeto as pontas", () => {
        expect(pointAlong(path, -5)).toEqual(path.points[0]);
        expect(pointAlong(path, 9999)).toEqual(path.points[path.points.length - 1]);
    });
});
