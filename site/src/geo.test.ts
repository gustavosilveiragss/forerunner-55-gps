import { describe, expect, it } from "vitest";
import { bearingDegrees, distanceMeters, distanceToSegment, quantizePoint, signedTurnDegrees } from "./geo";

const origin = { lat: -20.04, lon: -45.28 };

describe("geo", () => {
    it("mede um grau de latitude em cerca de 111 km", () => {
        const meters = distanceMeters(origin, { lat: origin.lat + 1, lon: origin.lon });
        expect(meters).toBeGreaterThan(111000);
        expect(meters).toBeLessThan(111400);
    });

    it("da o rumo nos quatro pontos cardeais", () => {
        expect(bearingDegrees(origin, { lat: origin.lat + 0.01, lon: origin.lon })).toBeCloseTo(0, 3);
        expect(bearingDegrees(origin, { lat: origin.lat, lon: origin.lon + 0.01 })).toBeCloseTo(90, 1);
        expect(bearingDegrees(origin, { lat: origin.lat - 0.01, lon: origin.lon })).toBeCloseTo(180, 3);
        expect(bearingDegrees(origin, { lat: origin.lat, lon: origin.lon - 0.01 })).toBeCloseTo(270, 1);
    });

    it("da a curva com sinal, positiva para a direita", () => {
        expect(signedTurnDegrees(0, 90)).toBe(90);
        expect(signedTurnDegrees(90, 0)).toBe(-90);
        expect(signedTurnDegrees(350, 10)).toBe(20);
        expect(signedTurnDegrees(10, 350)).toBe(-20);
    });

    it("arredonda para micrograus", () => {
        expect(quantizePoint({ lat: -20.03860004, lon: -45.27822009 })).toEqual({ lat: -20.0386, lon: -45.27822 });
    });

    it("mede a distancia ate o segmento e nao ate a reta infinita", () => {
        const start = { x: 0, y: 0 };
        const end = { x: 10, y: 0 };
        expect(distanceToSegment({ x: 5, y: 3 }, start, end)).toBe(3);
        expect(distanceToSegment({ x: 14, y: 3 }, start, end)).toBe(5);
        expect(distanceToSegment({ x: -3, y: 4 }, start, end)).toBe(5);
        expect(distanceToSegment({ x: 3, y: 4 }, start, start)).toBe(5);
    });
});
