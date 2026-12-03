import { describe, expect, it } from "vitest";
import { isPairingCode, normalizePairingCode, pairingAlphabet, pairingCodeLength } from "./pairingCode";

describe("pairingAlphabet", () => {
    it("tem 32 simbolos distintos, sem os que se confundem", () => {
        expect(pairingAlphabet).toHaveLength(32);
        expect(new Set(pairingAlphabet).size).toBe(32);
        expect(pairingAlphabet).not.toMatch(/[01OI]/);
    });
});

describe("normalizePairingCode", () => {
    it("poe em maiuscula e tira espacos e hifens", () => {
        expect(normalizePairingCode(" k7m 4qx\n")).toBe("K7M4QX");
        expect(normalizePairingCode("k7m-4qx")).toBe("K7M4QX");
    });
});

describe("isPairingCode", () => {
    it("aceita seis simbolos do alfabeto", () => {
        expect(isPairingCode("K7M4QX")).toBe(true);
        expect(isPairingCode("22222Z")).toBe(true);
    });

    it.each(["", "K7M4Q", "K7M4QXX", "K7M4Q0", "K7M4QO", "K7M4Q1", "K7M4QI", "k7m4qx", "K7M 4Q"])(
        "recusa %j",
        (text) => {
            expect(isPairingCode(text)).toBe(false);
            expect(pairingCodeLength).toBe(6);
        },
    );
});
