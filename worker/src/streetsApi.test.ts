import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import worker from "./index";
import type { Env } from "./env";
import { createFakeKv } from "./fakeKv";
import { createFakeLimiter } from "./fakeLimiter";
import { fitStreets } from "./routeStore";
import { sampleRouteBase64 } from "./testRoute";

const token = "k".repeat(40);
const apiKey = "chave-ors-de-teste";
const snapBody = { locations: [{ location: [-45.28, -20.04], name: "Rua das Flores", snapped_distance: 1 }] };
let env: Env;
let upstream: ReturnType<typeof vi.fn>;

function call(path: string, method: string, body?: unknown, bearer: string | null = token): Promise<Response> {
    const text = body === undefined ? undefined : JSON.stringify(body);
    const authorization: Record<string, string> = bearer === null ? {} : { Authorization: `Bearer ${bearer}` };
    const length: Record<string, string> =
        text === undefined ? {} : { "Content-Length": String(new TextEncoder().encode(text).length) };
    const headers = { "Content-Type": "application/json", ...authorization, ...length };

    return worker.fetch(new Request(`https://exemplo.test${path}`, { method, body: text, headers }), env);
}

const lookup = (body: unknown) => call("/api/streets", "POST", body);
const okResponse = () => new Response(JSON.stringify(snapBody), { headers: { "Content-Type": "application/json" } });

beforeEach(() => {
    env = { ROUTES: createFakeKv(), PAIRING_LIMITER: createFakeLimiter(), API_TOKEN: token, ORS_API_KEY: apiKey };
    upstream = vi.fn(async () => okResponse());
    vi.stubGlobal("fetch", upstream);
});

afterEach(() => {
    vi.unstubAllGlobals();
});

describe("consulta de ruas", () => {
    it("monta o pedido no servidor e devolve so os nomes", async () => {
        const response = await lookup({ points: [{ lat: -20.04, lon: -45.28 }] });
        const [url, init] = upstream.mock.calls[0] as [string, RequestInit];

        expect(response.status).toBe(200);
        expect(await response.json()).toEqual({ names: ["R. das Flores"] });
        expect(url).toBe("https://api.heigit.org/openrouteservice/v2/snap/cycling-regular/json");
        expect((init.headers as Record<string, string>)["Authorization"]).toBe(apiKey);
        expect(JSON.parse(String(init.body))).toEqual({ locations: [[-45.28, -20.04]], radius: 25 });
    });

    it("sem a chave configurada responde 503 sem consultar o mapa", async () => {
        env = { ...env, ORS_API_KEY: undefined };

        expect((await lookup({ points: [{ lat: -20.04, lon: -45.28 }] })).status).toBe(503);
        expect(upstream).not.toHaveBeenCalled();
    });

    it.each([
        ["erro do servidor", () => new Response("cota", { status: 429 })],
        ["corpo que nao e json", () => new Response("<html>", { status: 200 })],
        ["quantidade errada de itens", () => new Response(JSON.stringify({ locations: [] }), { status: 200 })],
    ])("responde 502 com %s", async (_, makeResponse) => {
        upstream.mockResolvedValueOnce(makeResponse());

        expect((await lookup({ points: [{ lat: -20.04, lon: -45.28 }] })).status).toBe(502);
    });

    it("responde 502 quando a rede falha", async () => {
        upstream.mockRejectedValueOnce(new Error("timeout"));

        expect((await lookup({ points: [{ lat: -20.04, lon: -45.28 }] })).status).toBe(502);
    });

    it.each([
        [{}],
        [{ points: [] }],
        [{ points: [{ lat: 91, lon: 0 }] }],
        [{ points: [{ lat: 0, lon: 181 }] }],
        [{ points: [{ lat: "0", lon: 0 }] }],
        [{ points: Array.from({ length: 256 }, () => ({ lat: 0, lon: 0 })) }],
    ])("recusa %j sem consultar o mapa", async (body) => {
        expect((await lookup(body)).status).toBe(400);
        expect(upstream).not.toHaveBeenCalled();
    });

    it("exige token e o metodo POST", async () => {
        expect((await call("/api/streets", "POST", { points: [] }, null)).status).toBe(401);
        expect((await call("/api/streets", "GET")).status).toBe(405);
        expect(upstream).not.toHaveBeenCalled();
    });
});

describe("rota com nomes de rua", () => {
    const putRoute = (streets?: unknown) =>
        call("/api/routes/1", "PUT", { name: "Casa", d: sampleRouteBase64, streets });

    it("guarda os nomes, devolve a contagem e entrega os nomes ao relogio", async () => {
        const saved = (await (await putRoute(["Rua A"])).json()) as { maneuvers: number; named: number };
        const stored = (await (await call("/api/routes/1", "GET")).json()) as { streets: string[] };

        expect(saved).toMatchObject({ maneuvers: 1, named: 1 });
        expect(stored.streets).toEqual(["Rua A"]);
    });

    it("sem nenhum nome, a rota fica sem o campo streets", async () => {
        const saved = (await (await putRoute([""])).json()) as { named: number };
        const stored = (await (await call("/api/routes/1", "GET")).json()) as Record<string, unknown>;

        expect(saved.named).toBe(0);
        expect(stored["streets"]).toBeUndefined();
    });

    it("recusa quantidade de nomes diferente da de curvas", async () => {
        expect((await putRoute(["Rua A", "Rua B"])).status).toBe(400);
    });
});

describe("fitStreets", () => {
    it("mantem as primeiras curvas que cabem e esvazia as outras sem mudar a quantidade", () => {
        const streets = ["Rua Um", "Rua Dois", "Rua Tres", "Rua Quatro"];
        const budget = 3 * streets.length + (8 + 1 - 3) + (10 + 1 - 3);

        expect(fitStreets(streets, budget)).toEqual(["Rua Um", "Rua Dois", "", ""]);
        expect(fitStreets(streets, 1000)).toEqual(streets);
        expect(fitStreets(streets, 0)).toEqual(["", "", "", ""]);
    });
});
