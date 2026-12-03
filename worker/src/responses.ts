const baseHeaders = { "Cache-Control": "no-store", "X-Content-Type-Options": "nosniff" };

export function jsonText(text: string, status = 200): Response {
    return new Response(text, { status, headers: { ...baseHeaders, "Content-Type": "application/json" } });
}

export function json(body: unknown, status = 200, extraHeaders: Record<string, string> = {}): Response {
    return new Response(JSON.stringify(body), {
        status,
        headers: { ...baseHeaders, "Content-Type": "application/json", ...extraHeaders },
    });
}

// Todo erro da API é JSON, porque o relógio pede JSON e trata corpo de outro tipo como erro de rede.
export function problem(message: string, status: number, extraHeaders: Record<string, string> = {}): Response {
    const headers = { ...baseHeaders, "Content-Type": "application/json", ...extraHeaders };

    return new Response(JSON.stringify({ error: message }), { status, headers });
}

export function noContent(): Response {
    return new Response(null, { status: 204, headers: baseHeaders });
}

export function methodNotAllowed(allowed: string): Response {
    return problem("method not allowed", 405, { Allow: allowed });
}
