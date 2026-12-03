import { describe, expect, it } from "vitest";
import { base64ToBytes, bytesToBase64 } from "./base64";

describe("base64", () => {
    it("volta igual para todos os tamanhos de resto", () => {
        for (const length of [0, 1, 2, 3, 4, 255, 256]) {
            const bytes = Uint8Array.from({ length }, (_, index) => (index * 37) % 256);
            expect(base64ToBytes(bytesToBase64(bytes))).toEqual(bytes);
        }
    });

    it("codifica como o padrao", () => {
        expect(bytesToBase64(Uint8Array.from([0, 1, 2, 3, 4]))).toBe("AAECAwQ=");
    });

    it.each(["AAEC AwQ=", "AAECAwQ", "AAECAwQ==", "AAE-AwQ=", "A", "=AAA", "AAECAwQ=\n"])("recusa %j", (text) => {
        expect(() => base64ToBytes(text)).toThrow(/base64 invalido/);
    });
});
