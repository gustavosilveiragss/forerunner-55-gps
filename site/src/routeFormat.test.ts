import { describe, expect, it } from "vitest";
import { decodeRoute, encodeRoute, type RouteContent } from "./routeFormat";

const sample: RouteContent = {
    points: [
        { lat: -20.0386, lon: -45.27822 },
        { lat: -20.0396, lon: -45.27822 },
        { lat: -20.0396, lon: -45.27522 },
        { lat: -20.0406, lon: -45.27522 },
    ],
    maneuvers: [
        { pointIndex: 1, kind: "left" },
        { pointIndex: 2, kind: "sharpRight" },
    ],
};

const firstPoint = { lat: -20.0386, lon: -45.27822 };

describe("routeFormat", () => {
    it("ocupa 11 bytes de cabecalho, 4 por ponto seguinte e 3 por manobra", () => {
        expect(encodeRoute(sample)).toHaveLength(11 + 3 * 4 + 2 + 2 * 3);
    });

    it("volta igual depois de codificar e decodificar", () => {
        expect(decodeRoute(encodeRoute(sample))).toEqual(sample);
    });

    it("recusa versao desconhecida, truncamento e codigo de manobra invalido", () => {
        const bytes = encodeRoute(sample);
        expect(() => decodeRoute(Uint8Array.from([9, ...bytes.slice(1)]))).toThrow();
        expect(() => decodeRoute(bytes.slice(0, bytes.length - 1))).toThrow();
        expect(() => decodeRoute(Uint8Array.from([...bytes.slice(0, bytes.length - 1), 99]))).toThrow();
        expect(() => decodeRoute(new Uint8Array(3))).toThrow();
    });

    it("recusa rota sem trecho, manobra nas pontas e salto grande demais", () => {
        expect(() => encodeRoute({ points: [firstPoint], maneuvers: [] })).toThrow();
        expect(() => encodeRoute({ points: sample.points, maneuvers: [{ pointIndex: 0, kind: "left" }] })).toThrow();
        expect(() => encodeRoute({ points: sample.points, maneuvers: [{ pointIndex: 3, kind: "left" }] })).toThrow();
        expect(() => encodeRoute({ points: [firstPoint, { lat: -20, lon: -49 }], maneuvers: [] })).toThrow();
    });

    it("aceita salto de 30000 microgrados e recusa 30001", () => {
        const shifted = (microDegrees: number) => ({
            lat: Math.round(firstPoint.lat * 1e6 + microDegrees) / 1e6,
            lon: firstPoint.lon,
        });
        const encodeJump = (microDegrees: number) =>
            encodeRoute({ points: [firstPoint, shifted(microDegrees)], maneuvers: [] });
        expect(decodeRoute(encodeJump(30000)).points[1]).toEqual(shifted(30000));
        expect(() => encodeJump(30001)).toThrow(/leg too long/);
    });

    it("recusa manobra repetida ou fora de ordem e coordenada fora da faixa", () => {
        const twice = [
            { pointIndex: 2, kind: "left" as const },
            { pointIndex: 1, kind: "right" as const },
        ];
        expect(() => encodeRoute({ points: sample.points, maneuvers: twice })).toThrow(/out of order/);
        expect(() => encodeRoute({ points: [firstPoint, { lat: 91, lon: 0 }], maneuvers: [] })).toThrow();
    });

    it("recusa no decode manobra apontando para fora dos pontos", () => {
        const bytes = encodeRoute(sample);
        const maneuverIndexOffset = bytes.length - 3 * 2 + 3;
        const corrupted = Uint8Array.from(bytes);
        corrupted[maneuverIndexOffset] = 3;
        expect(() => decodeRoute(corrupted)).toThrow(/outside the inner part/);
    });
});
