import { describe, expect, it } from "vitest";
import { maxRouteNameLength } from "../../site/src/slots";
import { InvalidInput, parseRouteInput } from "./routeInput";
import { buildPath, lengthMeters } from "../../site/src/path";
import { decodeRoute, maxRouteBytes } from "../../site/src/routeFormat";
import { bytesToBase64 } from "../../site/src/base64";
import { maxSizeRoute, routeBase64, sampleRouteBase64, sampleRouteBytes, shortRouteBase64 } from "./testRoute";

const valid = { name: "Casa", d: sampleRouteBase64 };

describe("parseRouteInput", () => {
    it("aceita rota valida e devolve o tamanho em bytes", () => {
        const content = decodeRoute(sampleRouteBytes);

        expect(parseRouteInput(valid)).toMatchObject({
            name: "Casa",
            encoded: sampleRouteBase64,
            byteLength: sampleRouteBytes.length,
            maneuverCount: content.maneuvers.length,
            streets: [],
        });

        expect(parseRouteInput(valid).lengthMeters).toBe(Math.round(lengthMeters(buildPath(content.points))));
    });

    it.each([null, 5, "texto", [], undefined])("recusa corpo %j", (body) => {
        expect(() => parseRouteInput(body)).toThrow(InvalidInput);
    });

    it.each([undefined, "", "   ", "a".repeat(maxRouteNameLength + 1), "Ca\nsa", "Ca\u0000sa", 7])(
        "recusa nome %j",
        (name) => {
            expect(() => parseRouteInput({ ...valid, name })).toThrow(/name must/);
        },
    );

    it.each([undefined, 5, "", "nao e base64!", "AAAA", sampleRouteBase64.slice(0, -4)])("recusa rota %j", (d) => {
        expect(() => parseRouteInput({ ...valid, d })).toThrow(InvalidInput);
    });

    it("recusa rota com menos de 100 m", () => {
        expect(() => parseRouteInput({ ...valid, d: shortRouteBase64 })).toThrow(/100 m/);
    });

    it("aceita a rota no teto de 8192 B e recusa 1 B a mais", () => {
        const atLimit = routeBase64(maxSizeRoute);
        expect(parseRouteInput({ ...valid, d: atLimit }).byteLength).toBe(maxRouteBytes);
        expect(() => parseRouteInput({ ...valid, d: bytesToBase64(new Uint8Array(maxRouteBytes + 1)) })).toThrow(
            /above 8192/,
        );
    });
});

describe("parseRouteInput, nomes de rua", () => {
    it("aceita um nome de rua por curva e recusa quantidade ou texto errados", () => {
        const count = decodeRoute(sampleRouteBytes).maneuvers.length;
        const streets = Array.from({ length: count }, (_, index) => `Rua ${index}`);

        expect(parseRouteInput({ ...valid, streets }).streets).toEqual(streets);
        expect(() => parseRouteInput({ ...valid, streets: streets.slice(1) })).toThrow(InvalidInput);
        expect(() => parseRouteInput({ ...valid, streets: [...streets, "a"] })).toThrow(InvalidInput);
        expect(() => parseRouteInput({ ...valid, streets: streets.map(() => "x".repeat(25)) })).toThrow(InvalidInput);
        expect(() => parseRouteInput({ ...valid, streets: streets.map(() => "a\nb") })).toThrow(InvalidInput);
        expect(() => parseRouteInput({ ...valid, streets: "Rua A" })).toThrow(InvalidInput);
    });
});

describe("parseRouteInput, nome", () => {
    it("apara espacos do nome", () => {
        expect(parseRouteInput({ ...valid, name: "  Casa  " }).name).toBe("Casa");
    });

    it("aceita nome com exatamente o tamanho maximo", () => {
        expect(parseRouteInput({ ...valid, name: "a".repeat(maxRouteNameLength) }).name).toHaveLength(
            maxRouteNameLength,
        );
    });

    it("conta o nome por caractere e nao por unidade UTF-16", () => {
        expect(parseRouteInput({ ...valid, name: "🚲".repeat(maxRouteNameLength) }).name).toHaveLength(
            maxRouteNameLength * 2,
        );
        expect(() => parseRouteInput({ ...valid, name: "🚲".repeat(maxRouteNameLength + 1) })).toThrow(/name must/);
    });

    it.each(["a\u202eb", "a\u2028b", "a\u0085b", "a\ufeffb", "a\ud83db"])("recusa caractere inseguro em %j", (name) => {
        expect(() => parseRouteInput({ ...valid, name })).toThrow(/name must/);
    });
});
