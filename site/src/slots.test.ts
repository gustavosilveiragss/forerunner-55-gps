import { describe, expect, it } from "vitest";
import { SLOT_COUNT, slotLabel, slotLabels } from "./slots";

describe("slots", () => {
    it("rotula os slots a partir de 1", () => {
        expect(slotLabel(0)).toBe("Route 1");
        expect(slotLabels()).toHaveLength(SLOT_COUNT);
    });

    it("recusa slot fora da faixa", () => {
        expect(() => slotLabel(SLOT_COUNT)).toThrow(RangeError);
        expect(() => slotLabel(-1)).toThrow(RangeError);
    });
});
