import { t } from "./i18n";
import { bytesToBase64 } from "./base64";
import type { LatLon } from "./geo";
import { SLOT_COUNT, type RouteSummary } from "./slots";

export type { RouteSummary };

export type ApiClient = {
    list: () => Promise<Array<RouteSummary | null>>;
    put: (slot: number, name: string, bytes: Uint8Array, streets: string[]) => Promise<RouteSummary>;
    streetNames: (samples: LatLon[]) => Promise<string[]>;
    remove: (slot: number) => Promise<void>;
};

export class ApiError extends Error {
    readonly status: number;

    constructor(status: number, message: string) {
        super(message);
        this.status = status;
    }
}

function isSummary(value: unknown): value is RouteSummary {
    const fields = value as Partial<RouteSummary> | null;

    const hasText = typeof fields?.name === "string" && typeof fields.updatedAt === "string";

    return hasText && typeof fields?.slot === "number" && typeof fields.bytes === "number";
}

function parseList(body: unknown): Array<RouteSummary | null> {
    const routes = (body as { routes?: unknown } | null)?.routes;
    const valid = Array.isArray(routes) && routes.length === SLOT_COUNT;

    if (!valid || !routes.every((route) => route === null || isSummary(route))) {
        throw new Error(t("errorUnexpectedResponse"));
    }

    return routes as Array<RouteSummary | null>;
}

function errorMessage(body: string): string {
    try {
        const message = (JSON.parse(body) as { error?: unknown } | null)?.error;

        return typeof message === "string" ? message : body;
    } catch {
        return body;
    }
}

async function failIfNotOk(response: Response): Promise<Response> {
    if (!response.ok) {
        throw new ApiError(response.status, errorMessage(await response.text()));
    }

    return response;
}

// O navegador envia o cookie de sessão sozinho. O token nunca passa pelo JavaScript da página.
export function createApiClient(fetcher: typeof fetch = (...args) => fetch(...args)): ApiClient {
    const request = async (path: string, init: RequestInit = {}) =>
        failIfNotOk(await fetcher(path, { ...init, credentials: "same-origin" }));

    return {
        async list() {
            return parseList(await (await request("/api/routes")).json());
        },
        async put(slot, name, bytes, streets) {
            const hasStreets = streets.some((street) => street.length > 0);
            const body = JSON.stringify({ name, d: bytesToBase64(bytes), ...(hasStreets ? { streets } : {}) });
            const headers = { "Content-Type": "application/json" };
            const response = await request(`/api/routes/${slot}`, { method: "PUT", body, headers });

            return (await response.json()) as RouteSummary;
        },
        async streetNames(samples) {
            const body = JSON.stringify({ points: samples });
            const headers = { "Content-Type": "application/json" };
            const answer = (await (await request("/api/streets", { method: "POST", body, headers })).json()) as {
                names?: unknown;
            };

            if (!Array.isArray(answer.names) || answer.names.length !== samples.length) {
                throw new Error(t("errorUnexpectedResponse"));
            }

            return answer.names.map((name) => (typeof name === "string" ? name : ""));
        },
        async remove(slot) {
            await request(`/api/routes/${slot}`, { method: "DELETE" });
        },
    };
}

// Troca o código do relógio por um cookie de sessão. O servidor responde 401 se o código não vale.
export async function redeemPairingCode(
    code: string,
    fetcher: typeof fetch = (...args) => fetch(...args),
): Promise<void> {
    const headers = { "Content-Type": "application/json" };
    const init: RequestInit = { method: "POST", headers, body: JSON.stringify({ code }), credentials: "same-origin" };

    await failIfNotOk(await fetcher("/api/pair/redeem", init));
}
