import { beforeEach, describe, expect, it } from "vitest";
import type { Env } from "./env";
import { createFakeKv } from "./fakeKv";
import { createFakeLimiter } from "./fakeLimiter";
import worker from "./index";
import { sampleRouteBase64 } from "./testRoute";

const token = "k".repeat(40);
const origin = "https://exemplo.test";
let env: Env;

const makeEnv = (overrides: Partial<Env> = {}): Env => ({
    ROUTES: createFakeKv(),
    PAIRING_LIMITER: createFakeLimiter(),
    API_TOKEN: token,
    ...overrides,
});

const bearer = { Authorization: `Bearer ${token}` };
const json = { "Content-Type": "application/json" };

beforeEach(() => {
    env = makeEnv();
});

async function issueCode(): Promise<string> {
    const response = await worker.fetch(
        new Request(`${origin}/api/pair/code`, { method: "POST", headers: bearer }),
        env,
    );
    expect(response.status).toBe(200);

    return ((await response.json()) as { code: string }).code;
}

const redeem = (body: string, headers: Record<string, string> = json) =>
    worker.fetch(new Request(`${origin}/api/pair/redeem`, { method: "POST", headers, body }), env);

const redeemCode = (code: string) => redeem(JSON.stringify({ code }));

async function sessionFor(code: string): Promise<string> {
    const response = await redeemCode(code);
    expect(response.status).toBe(200);

    return (response.headers.get("Set-Cookie") ?? "").split(";")[0] ?? "";
}

const withCookie = (path: string, cookie: string, init: RequestInit = {}) =>
    worker.fetch(new Request(`${origin}${path}`, { ...init, headers: { ...init.headers, Cookie: cookie } }), env);

describe("emitir codigo", () => {
    it("so o Bearer pede um codigo, nem o cookie de sessao serve", async () => {
        const cookie = await sessionFor(await issueCode());

        expect((await withCookie("/api/pair/code", cookie, { method: "POST" })).status).toBe(401);
        expect((await worker.fetch(new Request(`${origin}/api/pair/code`, { method: "POST" }), env)).status).toBe(401);
        expect((await worker.fetch(new Request(`${origin}/api/pair/code`, { headers: bearer }), env)).status).toBe(405);
    });

    it("devolve seis simbolos e o prazo", async () => {
        const response = await worker.fetch(
            new Request(`${origin}/api/pair/code`, { method: "POST", headers: bearer }),
            env,
        );

        expect(await response.json()).toMatchObject({
            code: expect.stringMatching(/^[2-9A-HJ-NP-Z]{6}$/),
            expiresInSeconds: 300,
        });
    });
});

describe("resgatar codigo", () => {
    it("troca o codigo por um cookie assinado, sem o token no corpo nem no cookie", async () => {
        const code = await issueCode();
        const response = await redeem(JSON.stringify({ code: `${code.slice(0, 3)} ${code.slice(3).toLowerCase()}` }));
        const cookie = response.headers.get("Set-Cookie") ?? "";

        expect(response.status).toBe(200);
        expect(await response.text()).not.toContain(token);

        expect(cookie).not.toContain(token);
        expect(cookie).toMatch(/^__Host-bikegps=\d+\.[A-Za-z0-9_-]{43};/);

        expect(cookie).toMatch(/HttpOnly/);
        expect(cookie).toMatch(/Secure/);
        expect(cookie).toMatch(/SameSite=Strict/);
        expect(cookie).toMatch(/Path=\//);
        expect(cookie).not.toMatch(/Domain/i);
    });

    it("o cookie autoriza ler, gravar e apagar rota", async () => {
        const cookie = await sessionFor(await issueCode());
        const body = JSON.stringify({ name: "Casa", d: sampleRouteBase64 });
        const put = {
            method: "PUT",
            body,
            headers: { ...json, "Content-Length": String(new TextEncoder().encode(body).length) },
        };

        expect((await withCookie("/api/routes", cookie)).status).toBe(200);
        expect((await withCookie("/api/routes/1", cookie, put)).status).toBe(200);
        expect((await withCookie("/api/routes/1", cookie, { method: "DELETE" })).status).toBe(204);
    });

    it("o codigo vale uma vez so", async () => {
        const code = await issueCode();

        expect((await redeemCode(code)).status).toBe(200);
        expect((await redeemCode(code)).status).toBe(401);
    });
});

describe("resgatar codigo errado", () => {
    it("recusa codigo errado, sem cookie e sem gastar o codigo certo", async () => {
        const code = await issueCode();
        const wrong = code === "AAAAAA" ? "BBBBBB" : "AAAAAA";

        for (let attempt = 0; attempt < 8; attempt++) {
            const response = await redeemCode(wrong);
            expect(response.status).toBe(401);
            expect(response.headers.get("Set-Cookie")).toBeNull();
        }

        expect((await redeemCode(code)).status).toBe(200);
    });

    it("cinquenta palpites em paralelo nao atrapalham o codigo certo", async () => {
        const code = await issueCode();
        const guesses = Array.from({ length: 50 }, (_, index) => redeemCode(`W${index}`.padEnd(6, "X")));

        expect((await Promise.all(guesses)).map((response) => response.status)).not.toContain(200);
        expect((await redeemCode(code)).status).toBe(200);
    });
});

describe("limite de tentativas", () => {
    it("depois do teto recusa com 429 ate o codigo certo", async () => {
        env = makeEnv({ PAIRING_LIMITER: createFakeLimiter(3) });
        const code = await issueCode();

        expect((await redeemCode("AAAAAA")).status).toBe(401);
        expect((await redeemCode("BBBBBB")).status).toBe(401);
        expect((await redeemCode("CCCCCC")).status).toBe(401);

        const blocked = await redeemCode(code);
        expect(blocked.status).toBe(429);
        expect(blocked.headers.get("Retry-After")).toBe("60");
        expect(blocked.headers.get("Set-Cookie")).toBeNull();
    });

    it("conta tambem o pedido mal formado", async () => {
        env = makeEnv({ PAIRING_LIMITER: createFakeLimiter(1) });

        expect((await redeem("{nao e json")).status).toBe(400);
        expect((await redeem("{nao e json")).status).toBe(429);
    });

    it("o codigo certo passa dentro do teto", async () => {
        env = makeEnv({ PAIRING_LIMITER: createFakeLimiter(2) });

        expect((await redeemCode("AAAAAA")).status).toBe(401);
        expect((await redeemCode(await issueCode())).status).toBe(200);
    });
});

describe("pedido invalido", () => {
    it("recusa corpo mal formado, tipo errado e metodo errado", async () => {
        expect((await redeem(JSON.stringify({ code: "curto" }))).status).toBe(400);
        expect((await redeem(JSON.stringify({ code: 123456 }))).status).toBe(400);
        expect((await redeem("{}")).status).toBe(400);
        expect((await redeem("{nao e json")).status).toBe(400);
        expect((await redeem(JSON.stringify({ code: "ABC234" }), { "Content-Type": "text/plain" })).status).toBe(415);
        expect((await worker.fetch(new Request(`${origin}/api/pair/redeem`), env)).status).toBe(405);
    });

    it("sem token configurado o servidor nem aceita resgate", async () => {
        env = makeEnv({ API_TOKEN: undefined });

        expect((await redeemCode("ABC234")).status).toBe(503);
    });

    it("nao responde CORS, entao outro site nao consegue chamar a API com o cookie", async () => {
        const preflight = (path: string) =>
            worker.fetch(
                new Request(`${origin}${path}`, { method: "OPTIONS", headers: { Origin: "https://outro.test" } }),
                env,
            );

        const responses = [
            await preflight("/api/pair/redeem"),
            await preflight("/api/routes/1"),
            await preflight("/api/routes"),
        ];

        for (const response of responses) {
            expect(response.status).toBeGreaterThanOrEqual(400);
            expect(response.headers.get("Access-Control-Allow-Origin")).toBeNull();
        }
    });
});
