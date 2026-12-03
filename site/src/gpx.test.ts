import { describe, expect, it } from "vitest";
import { parseGpx, parseGpxName } from "./gpx";

describe("parseGpx", () => {
    it("le trkpt com atributos em qualquer ordem e aspas", () => {
        const text = `<gpx><trk><trkseg>
            <trkpt lat="-19.7" lon="-45.2"><ele>900</ele></trkpt>
            <trkpt lon='-45.3' lat='-19.8'/>
        </trkseg></trk></gpx>`;
        expect(parseGpx(text)).toEqual([
            { lat: -19.7, lon: -45.2 },
            { lat: -19.8, lon: -45.3 },
        ]);
    });

    it("ignora waypoints e usa rtept so quando nao ha trkpt", () => {
        const routePoints = `<rtept lat="-19.7" lon="-45.2"/><rtept lat="-19.8" lon="-45.3"/>`;
        const text = `<gpx><wpt lat="1" lon="1"/><rte>${routePoints}</rte></gpx>`;
        expect(parseGpx(text)).toHaveLength(2);
    });

    it("recusa trilha com menos de 2 pontos", () => {
        expect(() => parseGpx(`<gpx><trk><trkseg><trkpt lat="1" lon="1"/></trkseg></trk></gpx>`)).toThrow();
        expect(() => parseGpx("nao e gpx")).toThrow();
    });

    it("recusa coordenada invalida ou fora da faixa", () => {
        expect(() => parseGpx(`<trkpt lat="91" lon="0"/><trkpt lat="0" lon="0"/>`)).toThrow();
        expect(() => parseGpx(`<trkpt lat="x" lon="0"/><trkpt lat="0" lon="0"/>`)).toThrow();
        expect(() => parseGpx(`<trkpt lon="0"/><trkpt lat="0" lon="0"/>`)).toThrow();
    });

    it("recusa numero que nao seja decimal simples", () => {
        for (const lat of [" ", "0x10", "1e1", "", "--1"]) {
            expect(() => parseGpx(`<trkpt lat="${lat}" lon="0"/><trkpt lat="1" lon="1"/>`)).toThrow(
                /invalid coordinate/,
            );
        }
    });

    it("ignora comentario e nao confunde atributo parecido", () => {
        const commented = `<!-- <trkpt lat="9" lon="9"/> -->`;
        const similar = `<trkpt data-lat="9" lat="-19.7" lon="-45.2"/>`;
        const text = `${commented}${similar}<trkpt lat="-19.8" lon="-45.3"/>`;
        expect(parseGpx(text)).toEqual([
            { lat: -19.7, lon: -45.2 },
            { lat: -19.8, lon: -45.3 },
        ]);
    });
});

describe("parseGpxName", () => {
    it("le o nome da trilha e decodifica as entidades", () => {
        expect(parseGpxName("<gpx><trk><name>Ida -&gt; parque &amp; rua</name><trkseg/></trk></gpx>")).toBe(
            "Ida -> parque & rua",
        );
    });

    it("nao confunde com o nome de um ponto nem de um waypoint", () => {
        expect(
            parseGpxName(
                "<gpx><wpt><name>Start</name></wpt><trk><trkseg><trkpt><name>TP1</name></trkpt></trkseg></trk></gpx>",
            ),
        ).toBeNull();
    });

    it("devolve nulo sem trilha ou sem nome", () => {
        expect(parseGpxName("<gpx><rte><name>x</name></rte></gpx>")).toBeNull();
        expect(parseGpxName("<gpx><trk><trkseg/></trk></gpx>")).toBeNull();
    });

    it("le CDATA e entidades numericas", () => {
        expect(parseGpxName("<trk><name><![CDATA[Praça & Cia]]></name><trkseg/></trk>")).toBe("Praça & Cia");
        expect(parseGpxName("<trk><name>Pra&#231;a &#x1F6B2;</name><trkseg/></trk>")).toBe("Praça 🚲");
    });

    it("deixa literal a entidade fora do intervalo ou desconhecida", () => {
        expect(parseGpxName("<trk><name>a&#0;b&#x110000;c&foo;</name><trkseg/></trk>")).toBe("a&#0;b&#x110000;c&foo;");
    });

    it("ignora nome dentro de comentario", () => {
        expect(parseGpxName("<trk><!-- <name>velho</name> --><name>novo</name><trkseg/></trk>")).toBe("novo");
    });
});
