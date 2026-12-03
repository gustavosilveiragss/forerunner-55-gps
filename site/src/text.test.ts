import { describe, expect, it } from "vitest";
import { countCharacters, hasUnsafeCharacter, replaceUnsafeCharacters, truncateCharacters } from "./text";

describe("text", () => {
    it.each([
        ["Casa", false],
        ["ação ✓ 🚲", false],
        ["Casa\n", true],
        ["a\u0000b", true],
        ["a\u007fb", true],
        ["a\u0085b", true],
        ["a b", true],
        ["a‮b", true],
        ["a⁦b", true],
        ["a﻿b", true],
        ["a\ud83db", true],
    ])("hasUnsafeCharacter(%j) é %s", (text, expected) => expect(hasUnsafeCharacter(text)).toBe(expected));

    it("troca cada caractere inseguro pelo substituto", () => {
        expect(replaceUnsafeCharacters("a\n\tb\u007f", " ")).toBe("a  b ");
    });

    it("conta e corta por caractere e nao por unidade UTF-16", () => {
        expect(countCharacters("a🚲b")).toBe(3);
        expect(truncateCharacters("a🚲b", 2)).toBe("a🚲");
        expect(truncateCharacters("abc", 10)).toBe("abc");
    });
});
