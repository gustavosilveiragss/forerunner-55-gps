import { isPairingCode, normalizePairingCode, pairingCodeLength } from "../../site/src/pairingCode";
import { readBoundedText } from "./body";
import type { Env } from "./env";
import { codeLifetimeSeconds, issuePairingCode, redeemPairingCode } from "./pairing";
import { json, methodNotAllowed, problem } from "./responses";
import { sessionCookie } from "./session";

const maxRedeemBodyBytes = 256;
const limiterKey = "redeem";

type PairingEnv = Pick<Env, "ROUTES" | "PAIRING_LIMITER">;

// Só o relógio, autenticado pelo token embutido, pede um código.
export async function issuePairing(request: Request, kv: KVNamespace): Promise<Response> {
    if (request.method !== "POST") {
        return methodNotAllowed("POST");
    }

    const randomBytes = crypto.getRandomValues(new Uint8Array(pairingCodeLength));
    const code = await issuePairingCode(kv, Date.now(), randomBytes);

    return json({ code, expiresInSeconds: codeLifetimeSeconds });
}

async function readSubmittedCode(request: Request): Promise<string | null> {
    const text = await readBoundedText(request, maxRedeemBodyBytes).catch(() => null);

    try {
        const code = (JSON.parse(text ?? "") as { code?: unknown } | null)?.code;

        return typeof code === "string" ? normalizePairingCode(code) : null;
    } catch {
        return null;
    }
}

// Rota pública: quem tem o código ganha um cookie de sessão assinado. O token nunca chega ao navegador.
// O limitador conta todo pedido, certo ou errado, e é o que impede chutar o código.
export async function redeemPairing(request: Request, env: PairingEnv, token: string): Promise<Response> {
    if (request.method !== "POST") {
        return methodNotAllowed("POST");
    }

    if (!(await env.PAIRING_LIMITER.limit({ key: limiterKey })).success) {
        return problem("too many attempts, wait a minute", 429, { "Retry-After": "60" });
    }

    if (!(request.headers.get("Content-Type") ?? "").startsWith("application/json")) {
        return problem("send application/json", 415);
    }

    const code = await readSubmittedCode(request);

    if (code === null || !isPairingCode(code)) {
        return problem("malformed code", 400);
    }

    if (!(await redeemPairingCode(env.ROUTES, code, Date.now()))) {
        return problem("invalid or expired code", 401);
    }

    return json({ ok: true }, 200, { "Set-Cookie": await sessionCookie(token, Date.now()) });
}
