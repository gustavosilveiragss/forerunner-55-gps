import { describe, expect, it } from "vitest";
import { hasBearerToken, hasUsableToken, isAuthorized } from "./auth";
import { sessionCookie } from "./session";

const token = "k".repeat(40);
const withHeader = (value?: string) =>
    new Request("https://exemplo.test/api/routes", value === undefined ? {} : { headers: { Authorization: value } });

describe("hasUsableToken", () => {
    it("recusa token ausente, vazio ou curto", () => {
        expect(hasUsableToken(undefined)).toBe(false);
        expect(hasUsableToken("")).toBe(false);
        expect(hasUsableToken("k".repeat(31))).toBe(false);
        expect(hasUsableToken("k".repeat(32))).toBe(true);
    });

    it("recusa token com caractere fora de letras, numeros, hifen e sublinhado", () => {
        expect(hasUsableToken("a".repeat(31) + "+")).toBe(false);
        expect(hasUsableToken("a".repeat(31) + "=")).toBe(false);
        expect(hasUsableToken("a".repeat(31) + "\n")).toBe(false);
        expect(hasUsableToken("a".repeat(129))).toBe(false);
        expect(hasUsableToken("aB3_-".repeat(8))).toBe(true);
    });
});

describe("isAuthorized", () => {
    it("aceita o token certo", async () => {
        expect(await isAuthorized(withHeader(`Bearer ${token}`), token)).toBe(true);
    });

    it.each([
        undefined,
        "",
        token,
        `Basic ${token}`,
        `Bearer ${token}x`,
        `Bearer ${token.slice(1)}`,
        `bearer ${token}`,
        "Bearer ",
    ])("recusa cabecalho %j", async (header) => {
        expect(await isAuthorized(withHeader(header), token)).toBe(false);
    });
});

describe("sessao por cookie", () => {
    const now = Date.parse("2026-12-02T12:00:00Z");
    const requestWith = (cookie: string) =>
        new Request("https://exemplo.test/api/routes", { headers: { Cookie: cookie } });
    const pairOf = async (secret: string, at = now) => (await sessionCookie(secret, at)).split(";")[0] ?? "";

    it("o cookie nao carrega o token", async () => {
        expect(await pairOf(token)).not.toContain(token);
    });

    it("autoriza com o cookie certo, sozinho ou entre outros", async () => {
        const cookie = await pairOf(token);

        expect(await isAuthorized(requestWith(cookie), token, now)).toBe(true);
        expect(await isAuthorized(requestWith(`a=1; ${cookie}; b=2`), token, now)).toBe(true);
    });

    it("o servidor confere a validade, nao so o navegador", async () => {
        const cookie = await pairOf(token);
        const afterSixMonths = now + 181 * 24 * 60 * 60 * 1000;

        expect(await isAuthorized(requestWith(cookie), token, afterSixMonths)).toBe(false);
        expect(await isAuthorized(requestWith(cookie), token, afterSixMonths - 2 * 24 * 60 * 60 * 1000)).toBe(true);
    });

    it("trocar o token invalida as sessoes antigas", async () => {
        const cookie = await pairOf(token);

        expect(await isAuthorized(requestWith(cookie), "n".repeat(40), now)).toBe(false);
    });

    it("recusa validade ou assinatura adulteradas", async () => {
        const [name, value] = (await pairOf(token)).split("=");
        const [expires, signature] = (value ?? "").split(".");
        const flipped = `${signature?.startsWith("A") ? "B" : "A"}${signature?.slice(1)}`;
        const longer = `${Number(expires) + 1000}.${signature}`;

        expect(await isAuthorized(requestWith(`${name}=${expires}.${flipped}`), token, now)).toBe(false);
        expect(await isAuthorized(requestWith(`${name}=${longer}`), token, now)).toBe(false);
    });

    it.each([
        "",
        "__Host-bikegps=",
        "__Host-bikegps=123.abc",
        `__Host-bikegps=${"9".repeat(13)}.${"A".repeat(43)}`,
        "outro=1.2",
    ])("recusa cookie fora do formato %j", async (cookie) => {
        expect(await isAuthorized(requestWith(cookie), token, now)).toBe(false);
    });

    it("o cookie nao vale como Bearer, que e o unico modo de pedir codigo de pareamento", async () => {
        const request = requestWith(await pairOf(token));

        expect(await hasBearerToken(request, token)).toBe(false);
    });
});
