import { describe, expect, it } from "vitest";
import { classifyTurn, detectManeuvers, type ManeuverKind } from "./maneuvers";
import { buildPath } from "./path";
import { walk, type Leg } from "./walk";

const origin = { lat: -20.04, lon: -45.28 };
const detect = (legs: Leg[]) => detectManeuvers(buildPath(walk(origin, legs, 15)));
const mirrored: Record<ManeuverKind, ManeuverKind> = {
    slightLeft: "slightRight",
    left: "right",
    sharpLeft: "sharpRight",
    slightRight: "slightLeft",
    right: "left",
    sharpRight: "sharpLeft",
    uTurn: "uTurn",
};
const kinds = (legs: Leg[]) => detect(legs).map((maneuver) => maneuver.kind);

describe("classifyTurn", () => {
    it.each([
        [10, null],
        [-29, null],
        [45, "slightRight"],
        [-45, "slightLeft"],
        [90, "right"],
        [-90, "left"],
        [140, "sharpRight"],
        [-150, "sharpLeft"],
        [175, "uTurn"],
        [-175, "uTurn"],
    ])("curva de %s graus vira %s", (degrees, kind) => expect(classifyTurn(degrees)).toBe(kind));
});

describe("detectManeuvers", () => {
    it("nao acha manobra em linha reta", () => {
        expect(kinds([{ bearing: 80, meters: 600 }])).toEqual([]);
    });

    it("acha a esquina a direita no vertice certo", () => {
        const found = detect([
            { bearing: 0, meters: 200 },
            { bearing: 90, meters: 200 },
        ]);
        expect(found).toHaveLength(1);
        expect(found[0]?.kind).toBe("right");
        expect(found[0]?.distanceMeters).toBeCloseTo(200, -1);
    });

    it("acha a esquina a esquerda e o retorno", () => {
        expect(
            kinds([
                { bearing: 0, meters: 200 },
                { bearing: 270, meters: 200 },
            ]),
        ).toEqual(["left"]);
        expect(
            kinds([
                { bearing: 0, meters: 200 },
                { bearing: 180, meters: 200 },
            ]),
        ).toEqual(["uTurn"]);
    });

    it("separa duas curvas de lados opostos proximas", () => {
        const legs = [
            { bearing: 0, meters: 200 },
            { bearing: 90, meters: 60 },
            { bearing: 0, meters: 200 },
        ];
        expect(kinds(legs)).toEqual(["right", "left"]);
    });
});

describe("detectManeuvers, curvas e limites", () => {
    it("ignora a curva suave de uma estrada", () => {
        const bend = Array.from({ length: 12 }, (_, step) => ({ bearing: step * 3, meters: 30 }));
        expect(kinds([{ bearing: 0, meters: 150 }, ...bend, { bearing: 33, meters: 150 }])).toEqual([]);
    });

    it("espelha esquerda e direita ao inverter o trajeto", () => {
        const legs = [
            { bearing: 0, meters: 200 },
            { bearing: 90, meters: 200 },
            { bearing: 20, meters: 200 },
        ];
        const reversedLegs = [...legs].reverse().map((leg) => ({ ...leg, bearing: (leg.bearing + 180) % 360 }));
        const expected = kinds(legs)
            .map((kind) => mirrored[kind])
            .reverse();
        expect(kinds(reversedLegs)).toEqual(expected);
    });
});

describe("detectManeuvers, curvas proximas e fechadas", () => {
    it("funde em uma so duas curvas do mesmo lado a 25 m uma da outra, limite da janela de 30 m", () => {
        const legs = [
            { bearing: 0, meters: 100 },
            { bearing: 90, meters: 25 },
            { bearing: 180, meters: 100 },
        ];
        expect(kinds(legs)).toEqual(["right"]);
    });

    it("separa as esquinas de uma quadra de 40 m", () => {
        const legs = [
            { bearing: 0, meters: 100 },
            { bearing: 90, meters: 40 },
            { bearing: 180, meters: 100 },
        ];
        expect(kinds(legs)).toEqual(["right", "right"]);
    });

    it("ignora a curva aberta de 90 graus feita em 135 m", () => {
        const bend = Array.from({ length: 9 }, (_, step) => ({ bearing: 10 * (step + 1), meters: 15 }));
        expect(kinds([{ bearing: 0, meters: 150 }, ...bend, { bearing: 90, meters: 150 }])).toEqual([]);
    });

    it("conta como uma so a curva fechada de 90 graus feita de varios vertices em 45 m", () => {
        const bend = Array.from({ length: 6 }, (_, step) => ({ bearing: 15 * (step + 1), meters: 7.5 }));
        const found = detect([{ bearing: 0, meters: 150 }, ...bend, { bearing: 90, meters: 150 }]);
        expect(found).toHaveLength(1);
        expect(found[0]?.turnDegrees).toBeGreaterThan(40);
    });

    it.each([35, 60, 90, 120, 150, 170])("acha uma unica manobra numa esquina de %s graus", (angle) => {
        expect(
            detect([
                { bearing: 0, meters: 200 },
                { bearing: angle, meters: 200 },
            ]),
        ).toHaveLength(1);
    });

    it("descarta curva a menos de 8 m das pontas, onde nao ha janela para medir", () => {
        expect(
            kinds([
                { bearing: 0, meters: 100 },
                { bearing: 90, meters: 5 },
            ]),
        ).toEqual([]);
        expect(
            kinds([
                { bearing: 90, meters: 5 },
                { bearing: 0, meters: 100 },
            ]),
        ).toEqual([]);
    });
});
