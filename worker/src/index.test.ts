import { beforeEach, describe, expect, it } from "vitest";
import worker from "./index";
import type { Env } from "./env";
import { createFakeKv } from "./fakeKv";
import { createFakeLimiter } from "./fakeLimiter";
import { sampleRouteBase64 } from "./testRoute";
import { SLOT_COUNT } from "../../site/src/slots";

const token = "k".repeat(40);
let env: Env;

type Options = { method?: string; body?: string; token?: string | null; headers?: Record<string, string> };

function call(path: string, options: Options = {}): Promise<Response> {
    const { method = "GET", body, headers = {} } = options;
    const bearer = options.token === undefined ? token : options.token;
    const authorization: Record<string, string> = bearer === null ? {} : { Authorization: `Bearer ${bearer}` };
    const contentLength: Record<string, string> =
        body === undefined ? {} : { "Content-Length": String(new TextEncoder().encode(body).length) };
    const request = new Request(`https://exemplo.test${path}`, {
        method,
        body,
        headers: { "Content-Type": "application/json", ...authorization, ...contentLength, ...headers },
    });

    return worker.fetch(request, env);
}

const put = (slot: number, body: unknown, headers?: Record<string, string>) =>
    call(`/api/routes/${slot}`, { method: "PUT", body: JSON.stringify(body), headers });

const makeEnv = (overrides: Partial<Env> = {}): Env => ({
    ROUTES: createFakeKv(),
    PAIRING_LIMITER: createFakeLimiter(),
    API_TOKEN: token,
    ...overrides,
});

beforeEach(() => {
    env = makeEnv();
});

describe("autenticacao", () => {
    it("falha fechado sem token configurado ou com token curto", async () => {
        env = makeEnv({ API_TOKEN: undefined });
        expect((await call("/api/routes")).status).toBe(503);
        env = makeEnv({ API_TOKEN: "curto" });
        expect((await call("/api/routes")).status).toBe(503);
        env = makeEnv({ API_TOKEN: `${"k".repeat(31)}+` });
        expect((await call("/api/routes")).status).toBe(503);
    });

    it("recusa sem cabecalho, com token errado e em rota desconhecida", async () => {
        expect((await call("/api/routes", { token: null })).status).toBe(401);
        expect((await call("/api/routes", { token: "x".repeat(40) })).status).toBe(401);
        expect((await call("/api/qualquer", { token: null })).status).toBe(401);
        expect((await call("/api/routes/1", { method: "DELETE", token: null })).status).toBe(401);
    });

    it("responde 404 fora de /api sem revelar nada", async () => {
        expect((await call("/outra", { token: null })).status).toBe(404);
    });
});

describe("rotas", () => {
    it("lista as vagas vazias", async () => {
        const response = await call("/api/routes");
        expect(response.status).toBe(200);
        expect(await response.json()).toEqual({ routes: Array.from({ length: SLOT_COUNT }, () => null) });
    });

    it("grava, lista, le e remove uma rota", async () => {
        const saved = await put(2, { name: "Casa", d: sampleRouteBase64 });
        expect(saved.status).toBe(200);

        const listing = (await (await call("/api/routes")).json()) as {
            routes: Array<{ slot: number; name: string; meters: number } | null>;
        };
        expect(listing.routes[1]).toMatchObject({ slot: 2, name: "Casa" });
        expect(listing.routes[0]).toBeNull();

        const fetched = await call("/api/routes/2");
        expect(fetched.headers.get("Cache-Control")).toBe("no-store");

        const savedBody = (await saved.clone().json()) as { updatedAt: string; meters: number };
        expect(savedBody.meters).toBeGreaterThan(100);
        expect(listing.routes[1]).toMatchObject({ meters: savedBody.meters });

        expect(await fetched.json()).toEqual({
            name: "Casa",
            d: sampleRouteBase64,
            updatedAt: savedBody.updatedAt,
            meters: savedBody.meters,
        });

        expect((await call("/api/routes/2", { method: "DELETE" })).status).toBe(204);
        expect((await call("/api/routes/2")).status).toBe(404);
    });

    it("regrava a mesma vaga", async () => {
        await put(1, { name: "Primeira", d: sampleRouteBase64 });
        await put(1, { name: "Segunda", d: sampleRouteBase64 });
        const listing = (await (await call("/api/routes")).json()) as { routes: Array<{ name: string } | null> };
        expect(listing.routes[0]?.name).toBe("Segunda");
    });

    it.each([
        "/api/routes/0",
        `/api/routes/${SLOT_COUNT + 1}`,
        "/api/routes/01",
        "/api/routes/1/x",
        "/api/routes/abc",
        "/api/routes/99999999999999999999",
    ])("responde 404 em %s", async (path) => {
        expect((await call(path)).status).toBe(404);
    });

    it("responde 405 para metodo nao previsto", async () => {
        expect((await call("/api/routes", { method: "POST", body: "{}" })).status).toBe(405);
        expect((await call("/api/routes/1", { method: "PATCH", body: "{}" })).status).toBe(405);
    });
});

describe("entrada invalida", () => {
    const body = { name: "Casa", d: sampleRouteBase64 };

    it("exige json, tamanho declarado e corpo pequeno", async () => {
        expect((await put(1, body, { "Content-Type": "text/plain" })).status).toBe(415);
        const withoutLength = new Request("https://exemplo.test/api/routes/1", {
            method: "PUT",
            body: JSON.stringify(body),
            headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}` },
        });
        expect((await worker.fetch(withoutLength, env)).status).toBe(411);
        expect((await put(1, { ...body, name: "a".repeat(30000) })).status).toBe(413);
    });

    it("recusa json quebrado, nome ruim e rota que nao e rota", async () => {
        expect((await call("/api/routes/1", { method: "PUT", body: "{nao e json" })).status).toBe(400);
        expect((await put(1, { ...body, name: "" })).status).toBe(400);
        expect((await put(1, { ...body, d: "AAAA" })).status).toBe(400);
        expect((await put(1, { ...body, d: "x!" })).status).toBe(400);
    });

    it("nao grava nada quando a entrada e recusada", async () => {
        await put(1, { ...body, d: "AAAA" });
        const listing = (await (await call("/api/routes")).json()) as { routes: unknown[] };
        expect(listing.routes.every((route) => route === null)).toBe(true);
    });
});

describe("limites do corpo", () => {
    const body = { name: "Casa", d: sampleRouteBase64 };

    it("mede o corpo em bytes mesmo com Content-Length mentindo", async () => {
        const heavy = JSON.stringify({ ...body, name: "é".repeat(13000) });
        const request = new Request("https://exemplo.test/api/routes/1", {
            method: "PUT",
            body: heavy,
            headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}`, "Content-Length": "100" },
        });

        expect(new TextEncoder().encode(heavy).length).toBeGreaterThan(24576);
        expect(heavy.length).toBeLessThan(24576);
        expect((await worker.fetch(request, env)).status).toBe(413);
    });

    it("recusa corpo que nao e utf-8", async () => {
        const request = new Request("https://exemplo.test/api/routes/1", {
            method: "PUT",
            body: Uint8Array.from([0x7b, 0xff, 0xfe, 0x7d]),
            headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}`, "Content-Length": "4" },
        });

        expect((await worker.fetch(request, env)).status).toBe(400);
    });
});

describe("falha do armazenamento", () => {
    it("responde 503 com Retry-After e sem detalhes, em vez de vazar o erro", async () => {
        env = makeEnv({
            ROUTES: {
                ...createFakeKv(),
                get: () => Promise.reject(new Error("kv caiu: segredo-interno")),
            } as KVNamespace,
        });
        const response = await call("/api/routes/1");

        expect(response.status).toBe(503);
        expect(response.headers.get("Retry-After")).toBe("5");
        expect(await response.text()).not.toContain("segredo-interno");
    });

    it("tambem protege a gravacao", async () => {
        env = makeEnv({ ROUTES: { ...createFakeKv(), put: () => Promise.reject(new Error("429")) } as KVNamespace });

        expect((await put(1, { name: "Casa", d: sampleRouteBase64 })).status).toBe(503);
    });
});

describe("erros em json", () => {
    async function expectProblem(response: Response, status: number): Promise<void> {
        expect(response.status).toBe(status);
        expect(response.headers.get("Content-Type")).toBe("application/json");
        expect(typeof ((await response.json()) as { error?: unknown }).error).toBe("string");
    }

    it("401, 404 e 503 trazem application/json com campo error", async () => {
        await expectProblem(await call("/api/routes", { token: null }), 401);
        await expectProblem(await call("/api/routes/1"), 404);

        env = makeEnv({ API_TOKEN: undefined });
        await expectProblem(await call("/api/routes"), 503);
    });
});
