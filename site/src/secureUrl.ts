const localHosts = new Set(["localhost", "127.0.0.1", "[::1]"]);

// O cookie de sessão é Secure: por http o navegador o descarta e o login nunca fica. Devolve o endereço https da
// mesma página, ou null quando já é https ou é desenvolvimento local.
export function secureUrlFor(href: string): string | null {
    const url = new URL(href);

    if (url.protocol !== "http:" || localHosts.has(url.hostname)) {
        return null;
    }

    url.protocol = "https:";

    return url.toString();
}
