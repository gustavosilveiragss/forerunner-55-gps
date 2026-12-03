import { describe, expect, it } from "vitest";
import { suggestRouteName } from "./routeName";
import { maxRouteNameLength } from "./slots";

describe("suggestRouteName", () => {
    it("usa o nome da trilha", () => {
        expect(suggestRouteName("<trk><name>Casa -&gt; Parque</name><trkseg/></trk>", "x.gpx")).toBe("Casa -> Parque");
    });

    it("cai para o nome do arquivo sem a extensao", () => {
        expect(suggestRouteName("<gpx/>", "casa-parque.GPX")).toBe("casa-parque");
        expect(suggestRouteName("<trk><name>   </name><trkseg/></trk>", "volta.gpx")).toBe("volta");
    });

    it("corta por caractere sem partir um emoji ao meio", () => {
        const name = suggestRouteName(`<trk><name>${"🚲".repeat(30)}</name><trkseg/></trk>`, "a.gpx");
        expect(name).toBe("🚲".repeat(maxRouteNameLength));
        expect(name).not.toMatch(/[\ud800-\udbff](?![\udc00-\udfff])/);
    });

    it("limpa controle, junta espacos e corta no limite sem sobrar espaco", () => {
        const name = suggestRouteName(
            `<trk><name>Casa\n\n  para   o trabalho pela ciclovia longa</name><trkseg/></trk>`,
            "a.gpx",
        );
        expect(name.length).toBeLessThanOrEqual(maxRouteNameLength);
        expect(name).toBe(name.trim());
        expect(name.startsWith("Casa para o trabalho")).toBe(true);
    });
});
