import { isValidToken } from "../../site/src/token";
import { hasValidSession } from "./session";

const bearerPattern = /^Bearer (\S+)$/;

export function hasUsableToken(token: string | undefined): token is string {
    return token !== undefined && isValidToken(token);
}

async function digest(text: string): Promise<Uint8Array> {
    return new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text)));
}

// Compara os resumos SHA-256 byte a byte sem parar no primeiro byte diferente.
async function sameSecret(expected: string, presented: string): Promise<boolean> {
    const [expectedDigest, presentedDigest] = await Promise.all([digest(expected), digest(presented)]);
    let difference = 0;

    expectedDigest.forEach((byte, index) => {
        difference |= byte ^ (presentedDigest[index] ?? 0);
    });

    return difference === 0;
}

// O relógio manda o token em Authorization: Bearer.
export async function hasBearerToken(request: Request, token: string): Promise<boolean> {
    const presented = bearerPattern.exec(request.headers.get("Authorization") ?? "")?.[1];

    return presented !== undefined && (await sameSecret(token, presented));
}

// O site manda o cookie de sessão que o pareamento gravou. Só o Bearer vale para pedir código de pareamento.
export async function isAuthorized(request: Request, token: string, now = Date.now()): Promise<boolean> {
    return (await hasBearerToken(request, token)) || (await hasValidSession(token, request.headers.get("Cookie"), now));
}
