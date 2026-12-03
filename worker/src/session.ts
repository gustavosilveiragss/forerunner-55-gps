import { base64ToBytes, bytesToBase64 } from "../../site/src/base64";

const cookieName = "__Host-bikegps";
const sessionDays = 180;
const secondsPerDay = 24 * 60 * 60;
const millisecondsPerSecond = 1000;
const signatureLength = 43;
const cookiePattern = new RegExp(`(?:^|;\\s*)${cookieName}=(\\d{1,12})\\.([A-Za-z0-9_-]{${signatureLength}})(?=;|$)`);
const hmac = { name: "HMAC", hash: "SHA-256" };

const signingKey = (token: string): Promise<CryptoKey> =>
    crypto.subtle.importKey("raw", new TextEncoder().encode(token), hmac, false, ["sign", "verify"]);

const messageOf = (expiresAt: number): Uint8Array => new TextEncoder().encode(`session.${expiresAt}`);

const toBase64Url = (bytes: Uint8Array): string =>
    bytesToBase64(bytes).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");

function fromBase64Url(text: string): Uint8Array {
    const padding = "=".repeat((4 - (text.length % 4)) % 4);

    return base64ToBytes(text.replace(/-/g, "+").replace(/_/g, "/") + padding);
}

// O cookie leva só a validade e uma assinatura HMAC feita com o token. O token em si nunca sai do servidor,
// o servidor confere a validade, e trocar o token invalida todas as sessões.
// __Host- exige Secure, Path=/ e nenhum Domain. HttpOnly esconde o cookie do JavaScript da página.
// SameSite=Strict impede que outro site faça o navegador enviá-lo, o que barra CSRF.
export async function sessionCookie(token: string, now: number): Promise<string> {
    const expiresAt = Math.floor(now / millisecondsPerSecond) + sessionDays * secondsPerDay;
    const signature = new Uint8Array(await crypto.subtle.sign(hmac, await signingKey(token), messageOf(expiresAt)));
    const value = `${expiresAt}.${toBase64Url(signature)}`;

    return `${cookieName}=${value}; Max-Age=${sessionDays * secondsPerDay}; Path=/; Secure; HttpOnly; SameSite=Strict`;
}

export async function hasValidSession(token: string, cookieHeader: string | null, now: number): Promise<boolean> {
    const [, expires, signature] = cookiePattern.exec(cookieHeader ?? "") ?? [];

    if (expires === undefined || signature === undefined || Number(expires) <= now / millisecondsPerSecond) {
        return false;
    }

    return crypto.subtle.verify(hmac, await signingKey(token), fromBase64Url(signature), messageOf(Number(expires)));
}
