import { describe, expect, it } from "vitest";
import { ApiError, createApiClient, redeemPairingCode } from "./api";
import { SLOT_COUNT } from "./slots";

type Call = { url: string; init: RequestInit };

function fakeFetch(respond: (call: Call) => Response): { fetcher: typeof fetch; calls: Call[] } {
    const calls: Call[] = [];
    const fetcher = (async (input: RequestInfo | URL, init: RequestInit = {}) => {
        const call = { url: String(input), init };
        calls.push(call);

        return respond(call);
    }) as typeof fetch;

    return { fetcher, calls };
}

const emptyList = { routes: Array.from({ length: SLOT_COUNT }, () => null) };
const jsonResponse = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status });

describe("createApiClient", () => {
    it("lista as vagas sem token no cabecalho, deixando o cookie por conta do navegador", async () => {
        const { fetcher, calls } = fakeFetch(() => jsonResponse(emptyList));
        const routes = await createApiClient(fetcher).list();

        expect(routes).toEqual(emptyList.routes);
        expect(calls[0]?.url).toBe("/api/routes");
        expect(calls[0]?.init.credentials).toBe("same-origin");
        expect(JSON.stringify(calls[0]?.init.headers ?? {})).not.toMatch(/authorization/i);
    });

    it("envia a rota em base64 como json", async () => {
        const summary = { slot: 2, name: "Casa", bytes: 3, updatedAt: "2026-12-02T12:00:00Z" };
        const { fetcher, calls } = fakeFetch(() => jsonResponse(summary));
        const saved = await createApiClient(fetcher).put(2, "Casa", Uint8Array.from([0, 1, 2]), []);

        expect(saved).toEqual(summary);
        expect(calls[0]?.url).toBe("/api/routes/2");
        expect(calls[0]?.init.method).toBe("PUT");
        expect(JSON.parse(String(calls[0]?.init.body))).toEqual({ name: "Casa", d: "AAEC" });
    });

    it("remove uma vaga", async () => {
        const { fetcher, calls } = fakeFetch(() => new Response(null, { status: 204 }));
        await createApiClient(fetcher).remove(3);

        expect(calls[0]).toMatchObject({ url: "/api/routes/3", init: { method: "DELETE" } });
    });

    it("transforma resposta de erro em ApiError com o status", async () => {
        const { fetcher } = fakeFetch(() => new Response('{"error":"nao autorizado"}', { status: 401 }));
        const failure = await createApiClient(fetcher)
            .list()
            .catch((error: unknown) => error);

        expect(failure).toBeInstanceOf(ApiError);
        expect(failure).toMatchObject({ status: 401, message: "nao autorizado" });
    });

    it("recusa vaga sem updatedAt", async () => {
        const incomplete = { slot: 1, name: "Casa", bytes: 56 };
        const { fetcher } = fakeFetch(() => jsonResponse({ routes: [incomplete, null, null, null, null] }));

        await expect(createApiClient(fetcher).list()).rejects.toThrow(/unexpected response/);
    });

    it.each([{ routes: [] }, { routes: [1, 2, 3, 4, 5] }, {}, null])(
        "recusa lista fora do formato %j",
        async (body) => {
            const { fetcher } = fakeFetch(() => jsonResponse(body));

            await expect(createApiClient(fetcher).list()).rejects.toThrow(/unexpected response/);
        },
    );
});

describe("nomes de rua no cliente", () => {
    it("envia os nomes de rua so quando ha algum", async () => {
        const { fetcher, calls } = fakeFetch(() => jsonResponse({ slot: 1, name: "A", bytes: 3, updatedAt: "x" }));
        const client = createApiClient(fetcher);
        await client.put(1, "A", Uint8Array.from([0, 1, 2]), ["Rua A", ""]);
        await client.put(1, "A", Uint8Array.from([0, 1, 2]), ["", ""]);

        expect(JSON.parse(String(calls[0]?.init.body))).toEqual({ name: "A", d: "AAEC", streets: ["Rua A", ""] });
        expect(JSON.parse(String(calls[1]?.init.body))).toEqual({ name: "A", d: "AAEC" });
    });

    it("pede os nomes das curvas e confere a quantidade", async () => {
        const { fetcher, calls } = fakeFetch(() => jsonResponse({ names: ["R. A", ""] }));
        const names = await createApiClient(fetcher).streetNames([
            { lat: 1, lon: 2 },
            { lat: 3, lon: 4 },
        ]);

        expect(names).toEqual(["R. A", ""]);
        expect(calls[0]).toMatchObject({ url: "/api/streets", init: { method: "POST" } });
        expect(JSON.parse(String(calls[0]?.init.body))).toEqual({
            points: [
                { lat: 1, lon: 2 },
                { lat: 3, lon: 4 },
            ],
        });
    });

    it("recusa resposta com outra quantidade de nomes", async () => {
        const { fetcher } = fakeFetch(() => jsonResponse({ names: ["R. A"] }));

        await expect(
            createApiClient(fetcher).streetNames([
                { lat: 1, lon: 2 },
                { lat: 3, lon: 4 },
            ]),
        ).rejects.toThrow();
    });
});

describe("redeemPairingCode", () => {
    it("envia o codigo como json e aceita a resposta", async () => {
        const { fetcher, calls } = fakeFetch(() => jsonResponse({ ok: true }));
        await redeemPairingCode("ABC234", fetcher);

        expect(calls[0]?.url).toBe("/api/pair/redeem");
        expect(calls[0]?.init).toMatchObject({ method: "POST", credentials: "same-origin" });
        expect(JSON.parse(String(calls[0]?.init.body))).toEqual({ code: "ABC234" });
    });

    it("lança ApiError com a mensagem do servidor quando o codigo nao vale", async () => {
        const { fetcher } = fakeFetch(() => jsonResponse({ error: "codigo invalido ou expirado" }, 401));
        const failure = await redeemPairingCode("ABC234", fetcher).catch((error: unknown) => error);

        expect(failure).toBeInstanceOf(ApiError);
        expect(failure).toMatchObject({ status: 401, message: "codigo invalido ou expirado" });
    });
});
