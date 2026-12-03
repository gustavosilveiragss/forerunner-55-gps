import { describe, expect, it } from "vitest";
import { simplifyPath } from "./simplify";
import { walk } from "./walk";

const origin = { lat: -20.04, lon: -45.28 };

describe("simplifyPath", () => {
    it("derruba pontos alinhados e mantem as pontas", () => {
        const points = walk(origin, [{ bearing: 90, meters: 500 }], 25);
        const simplified = simplifyPath(points, 3);
        expect(simplified).toEqual([points[0], points[points.length - 1]]);
    });

    it("mantem o vertice de uma esquina", () => {
        const points = walk(
            origin,
            [
                { bearing: 0, meters: 200 },
                { bearing: 90, meters: 200 },
            ],
            25,
        );
        expect(simplifyPath(points, 3)).toHaveLength(3);
    });

    it("nao altera trilha de 2 pontos", () => {
        const points = walk(origin, [{ bearing: 45, meters: 10 }], 10);
        expect(simplifyPath(points, 3)).toEqual(points);
    });

    it("mantem a volta de uma rota de ida e volta que termina perto da origem", () => {
        const points = walk(
            origin,
            [
                { bearing: 0, meters: 2000 },
                { bearing: 180, meters: 1990 },
            ],
            5,
        );
        const simplified = simplifyPath(points, 3);
        const turnaround = simplified.find((point) => point.lat > origin.lat + 0.017);
        expect(simplified.length).toBeGreaterThanOrEqual(3);
        expect(turnaround).toBeDefined();
    });

    it("mantem a volta de um circuito fechado", () => {
        const loop = [
            { bearing: 0, meters: 300 },
            { bearing: 90, meters: 300 },
            { bearing: 180, meters: 300 },
            { bearing: 270, meters: 300 },
        ];
        expect(simplifyPath(walk(origin, loop, 25), 3)).toHaveLength(5);
    });
});
