const tokenPattern = /^[A-Za-z0-9_-]{32,128}$/;

export function isValidToken(text: string): boolean {
    return tokenPattern.test(text);
}
