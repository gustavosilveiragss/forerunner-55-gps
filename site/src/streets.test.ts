import { describe, expect, it } from "vitest";
import { distanceMeters, type LatLon } from "./geo";
import { cleanStreetName, namesFromSnap, streetSamples } from "./streets";
import { walk } from "./walk";

const origin: LatLon = { lat: -20.04, lon: -45.28 };

describe("streetSamples", () => {
    it("pega um ponto 15 m depois de cada curva, no trecho que segue", () => {
        const points = walk(
            origin,
            [
                { bearing: 0, meters: 100 },
                { bearing: 90, meters: 100 },
            ],
            10,
        );
        const corner = points[10] ?? origin;
        const [sample] = streetSamples({ points, maneuvers: [{ pointIndex: 10, kind: "right" }] });

        expect(distanceMeters(corner, sample ?? origin)).toBeCloseTo(15, 0);
        expect(sample?.lat).toBeCloseTo(corner.lat, 5);
        expect(sample?.lon).toBeGreaterThan(corner.lon);
    });

    it("para no fim da rota quando a curva está a menos de 15 m dele", () => {
        const points = walk(origin, [{ bearing: 0, meters: 50 }], 10);
        const last = points[points.length - 1] ?? origin;
        const [sample] = streetSamples({ points, maneuvers: [{ pointIndex: points.length - 2, kind: "left" }] });

        expect(distanceMeters(last, sample ?? origin)).toBeLessThan(1);
    });
});

describe("namesFromSnap", () => {
    const snapped = (name: unknown) => ({ location: [-45.28, -20.04], name, snapped_distance: 0.4 });

    it("devolve um nome limpo por ponto, vazio onde nao achou via", () => {
        const body = { locations: [snapped("Rua das Flores"), null, snapped("Avenida das Palmeiras")] };

        expect(namesFromSnap(body, 3)).toEqual(["R. das Flores", "", "Av. das Palmeiras"]);
    });

    it("trata via sem nome (vazia, hifen ou ausente) como vazio", () => {
        const body = { locations: [snapped(""), snapped("-"), snapped(undefined), snapped(7)] };

        expect(namesFromSnap(body, 4)).toEqual(["", "", "", ""]);
    });

    it("recusa resposta que nao tem um item por ponto", () => {
        expect(() => namesFromSnap({ locations: [null] }, 2)).toThrow(/unexpected/);
        expect(() => namesFromSnap({ error: "cota" }, 1)).toThrow(/unexpected/);
        expect(() => namesFromSnap(null, 1)).toThrow(/unexpected/);
    });
});

describe("cleanStreetName", () => {
    it.each([
        ["Rua Mateus Leme", "R. Mateus Leme"],
        ["  Rua   com\u0000controle ", "R. com controle"],
        ["Alameda Dom Pedro II", "Al. Dom Pedro II"],
        ["Beco do Sapo", "Beco do Sapo"],
        ["Avenida Marechal Floriano", "Av. Marechal Floriano"],
        ["Avenida Presidente Affonso Camargo", "Av. Presidente Affonso C"],
        ["Rua Desembargador Westphalen", "R. Desembargador Westpha"],
        ["Bairro Alto Muito Comprido Mesmo", "Bairro Alto Muito Compri"],
    ])("%j vira %j", (raw, clean) => expect(cleanStreetName(raw)).toBe(clean));
});
