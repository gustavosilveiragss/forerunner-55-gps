import { describe, expect, it } from "vitest";
import { secureUrlFor } from "./secureUrl";

describe("secureUrlFor", () => {
    it("leva uma página http para https, mantendo caminho e busca", () => {
        expect(secureUrlFor("http://bike.example.com/")).toBe("https://bike.example.com/");
        expect(secureUrlFor("http://bike.example.com/a/b?x=1#h")).toBe("https://bike.example.com/a/b?x=1#h");
    });

    it("deixa o https como está", () => {
        expect(secureUrlFor("https://bike.example.com/")).toBeNull();
    });

    it("não mexe no desenvolvimento local", () => {
        expect(secureUrlFor("http://localhost:5173/")).toBeNull();
        expect(secureUrlFor("http://127.0.0.1:8787/")).toBeNull();
        expect(secureUrlFor("http://[::1]:8787/")).toBeNull();
    });
});
