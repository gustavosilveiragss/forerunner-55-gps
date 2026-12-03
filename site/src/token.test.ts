import { describe, expect, it } from "vitest";
import { isValidToken } from "./token";

describe("isValidToken", () => {
    it("aceita 32 a 128 caracteres de letras, numeros, hifen e sublinhado", () => {
        expect(isValidToken("a1b2c3d4".repeat(4))).toBe(true);
        expect(isValidToken("aB3_-".repeat(25))).toBe(true);
    });

    it.each([
        "",
        "curto",
        "a".repeat(31),
        "a".repeat(129),
        `${"a".repeat(31)}!`,
        `${"a".repeat(31)} `,
        `${"a".repeat(31)}+`,
    ])("recusa %j", (text) => expect(isValidToken(text)).toBe(false));
});
