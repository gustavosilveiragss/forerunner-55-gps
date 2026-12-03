import { afterEach, describe, expect, it } from "vitest";
import { setLanguage } from "./i18n";
import { compileRoute } from "./routeCompiler";
import { formatAge, formatDistance, previewOf } from "./routeSummary";
import { fiveTurnsGpx } from "./testRoutes";

describe("formatDistance", () => {
    it.each([
        [0, "0 m"],
        [94.4, "94 m"],
        [999.4, "999 m"],
        [1000, "1.0 km"],
        [1566, "1.6 km"],
        [52810, "52.8 km"],
    ])("%s vira %s", (meters, text) => expect(formatDistance(meters)).toBe(text));
});

describe("formatAge", () => {
    const now = Date.parse("2026-12-02T12:00:00Z");

    it.each([
        ["2026-12-02T11:59:40Z", "now"],
        ["2026-12-02T11:55:00Z", "5 min ago"],
        ["2026-12-02T09:00:00Z", "3 h ago"],
        ["2026-11-30T12:00:00Z", "2 d ago"],
        ["invalid date", "now"],
    ])("%s vira %s", (updatedAt, text) => expect(formatAge(updatedAt, now)).toBe(text));
});

describe("previewOf", () => {
    it("resume a rota de cinco curvas", () => {
        const preview = previewOf(compileRoute(fiveTurnsGpx));
        expect(preview.distance).toBe("1.6 km");
        expect(preview.bytes).toBe(52);
        expect(preview.maneuvers.map((maneuver) => maneuver.label)).toEqual([
            "Left",
            "Right",
            "Left",
            "Slight right",
            "Left",
        ]);
        expect(preview.maneuvers[0]?.distance).toBe("94 m");
    });

    it("acrescenta o nome da rua a cada curva que tem nome", () => {
        const preview = previewOf(compileRoute(fiveTurnsGpx), ["Rua A", "", "Rua C"]);

        expect(preview.maneuvers.map((maneuver) => maneuver.label)).toEqual([
            "Left · Rua A",
            "Right",
            "Left · Rua C",
            "Slight right",
            "Left",
        ]);
    });
});

describe("em português", () => {
    afterEach(() => setLanguage("en"));

    it("usa vírgula decimal e os textos em português", () => {
        setLanguage("pt-BR");
        const now = Date.parse("2026-12-02T12:00:00Z");

        expect(formatDistance(1566)).toBe("1,6 km");
        expect(formatAge("2026-12-02T11:55:00Z", now)).toBe("há 5 min");
        expect(formatAge("2026-12-02T11:59:40Z", now)).toBe("agora");
        expect(previewOf(compileRoute(fiveTurnsGpx)).maneuvers[3]?.label).toBe("Leve à direita");
    });
});
