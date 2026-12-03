import { beforeEach, describe, expect, it } from "vitest";
import worker from "./index";
import type { Env } from "./env";
import { createFakeKv } from "./fakeKv";
import { createFakeLimiter } from "./fakeLimiter";

const token = "k".repeat(40);
let env: Env;

function call(path: string, method = "GET", body?: unknown, bearer: string | null = token): Promise<Response> {
    const text = body === undefined ? undefined : JSON.stringify(body);
    const headers: Record<string, string> = { "Content-Type": "application/json" };

    if (bearer !== null) {
        headers["Authorization"] = `Bearer ${bearer}`;
    }

    if (text !== undefined) {
        headers["Content-Length"] = String(new TextEncoder().encode(text).length);
    }

    return worker.fetch(new Request(`https://exemplo.test${path}`, { method, body: text, headers }), env);
}

const send = (ride: string, seq: number, ...lines: string[]) => call("/api/logs", "POST", { ride, seq, lines });

beforeEach(() => {
    env = { ROUTES: createFakeKv(), PAIRING_LIMITER: createFakeLimiter(), API_TOKEN: token };
});

describe("logs do relogio", () => {
    it("grava as partes e devolve o log inteiro na ordem", async () => {
        expect((await send("1796208123", 1, "segunda")).status).toBe(200);
        expect((await send("1796208123", 0, "primeira", "meio")).status).toBe(200);

        const response = await call("/api/logs/1796208123");

        expect(response.headers.get("Content-Type")).toContain("text/plain");
        expect(await response.text()).toBe("primeira\nmeio\nsegunda\n");
    });

    it("lista as pedaladas com partes e bytes", async () => {
        await send("1796208123", 0, "abc");
        await send("1796208123", 1, "d", "e");
        await send("1796209999", 0, "x");

        const listing = (await (await call("/api/logs")).json()) as {
            rides: Array<{ ride: string; parts: number; bytes: number }>;
        };

        expect(listing.rides).toHaveLength(2);
        expect(listing.rides.find((entry) => entry.ride === "1796208123")).toMatchObject({ parts: 2, bytes: 8 });
    });

    it("regrava a mesma parte sem duplicar", async () => {
        await send("1796208123", 0, "velha");
        await send("1796208123", 0, "nova");

        expect(await (await call("/api/logs/1796208123")).text()).toBe("nova\n");
    });
});

describe("validacao dos logs", () => {
    it.each([
        [{ ride: "ABC", seq: 0, lines: ["x"] }],
        [{ ride: "1796208123", seq: -1, lines: ["x"] }],
        [{ ride: "1796208123", seq: 1.5, lines: ["x"] }],
        [{ ride: "1796208123", seq: 0, lines: [] }],
        [{ ride: "1796208123", seq: 0, lines: ["x".repeat(8193)] }],
        [{ ride: "1796208123", seq: 0, lines: [1] }],
        [{ ride: "1796208123", seq: 0, lines: Array.from({ length: 201 }, () => "x") }],
        [{ ride: "1796208123", seq: 0, text: "x" }],
        [{ ride: "1796208123", seq: 0 }],
    ])("recusa %j", async (body) => {
        expect((await call("/api/logs", "POST", body)).status).toBe(400);
    });

    it("percorre todas as paginas do list e le as partes em lotes", async () => {
        env = { ...env, ROUTES: createFakeKv(15) };

        for (let sequence = 0; sequence < 120; sequence++) {
            await send("1796208123", sequence, `parte ${sequence}`);
        }

        await send("1796209999", 0, "outra");

        const listing = (await (await call("/api/logs")).json()) as { rides: Array<{ ride: string; parts: number }> };
        const lines = (await (await call("/api/logs/1796208123")).text()).trimEnd().split("\n");

        expect(listing.rides.map((entry) => entry.parts).sort()).toEqual([1, 120]);
        expect(lines).toHaveLength(120);
        expect(lines[0]).toBe("parte 0");
        expect(lines[119]).toBe("parte 119");
    });

    it("aceita o corpo sem Content-Length, que o proxy do celular pode omitir", async () => {
        const body = JSON.stringify({ ride: "1796208123", seq: 0, lines: ["a"] });
        const headers = { "Content-Type": "application/json", Authorization: `Bearer ${token}` };
        const request = new Request("https://exemplo.test/api/logs", { method: "POST", body, headers });

        expect((await worker.fetch(request, env)).status).toBe(200);
        expect(await (await call("/api/logs/1796208123")).text()).toBe("a\n");
    });

    it("exige token, metodo e caminho validos", async () => {
        expect((await call("/api/logs", "GET", undefined, null)).status).toBe(401);
        expect((await call("/api/logs", "DELETE")).status).toBe(405);
        expect((await call("/api/logs/1796208123", "POST", {})).status).toBe(405);
        expect((await call("/api/logs/1796208123")).status).toBe(404);
        expect((await call("/api/logs/ab")).status).toBe(404);
    });
});
