import { hasBearerToken, hasUsableToken, isAuthorized } from "./auth";
import type { Env } from "./env";
import { issuePairing, redeemPairing } from "./pairingApi";
import { handleLogs } from "./logsApi";
import { problem } from "./responses";
import { handleRoutes } from "./routesApi";
import { handleStreets } from "./streetsApi";

async function route(request: Request, env: Env, token: string, pathname: string): Promise<Response> {
    if (pathname === "/api/pair/redeem") {
        return redeemPairing(request, env, token);
    }

    if (pathname === "/api/pair/code") {
        return (await hasBearerToken(request, token)) ? issuePairing(request, env.ROUTES) : unauthorized();
    }

    if (!(await isAuthorized(request, token))) {
        return unauthorized();
    }

    if (pathname === "/api/logs" || pathname.startsWith("/api/logs/")) {
        return handleLogs(request, env.ROUTES, pathname);
    }

    if (pathname === "/api/streets") {
        return handleStreets(request, env.ORS_API_KEY);
    }

    return handleRoutes(request, env.ROUTES, pathname);
}

const unauthorized = (): Response => problem("unauthorized", 401, { "WWW-Authenticate": "Bearer" });

export default {
    async fetch(request: Request, env: Env): Promise<Response> {
        const { pathname } = new URL(request.url);

        if (!pathname.startsWith("/api/")) {
            return problem("not found", 404);
        }

        if (!hasUsableToken(env.API_TOKEN)) {
            return problem("server has no token configured", 503);
        }

        try {
            return await route(request, env, env.API_TOKEN, pathname);
        } catch {
            return problem("storage unavailable, try again", 503, { "Retry-After": "5" });
        }
    },
} satisfies ExportedHandler<Env>;
