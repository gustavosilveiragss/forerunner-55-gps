// Limitador de pedidos em memória: deixa passar `allowed` pedidos e recusa os seguintes.
export function createFakeLimiter(allowed = Number.POSITIVE_INFINITY): RateLimit {
    let used = 0;

    return {
        limit: async () => ({ success: ++used <= allowed }),
    };
}
