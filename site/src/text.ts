const unsafeRanges: Array<[number, number]> = [
    [0x00, 0x1f],
    [0x7f, 0x9f],
    [0x200e, 0x200f],
    [0x2028, 0x2029],
    [0x202a, 0x202e],
    [0x2066, 0x2069],
    [0xd800, 0xdfff],
    [0xfeff, 0xfeff],
];

// Controles, separadores de linha, marcas de direção e surrogate solto. Texto assim não entra em nome de rota.
function isUnsafeCharacter(character: string): boolean {
    const code = character.codePointAt(0) ?? 0;

    return unsafeRanges.some(([first, last]) => code >= first && code <= last);
}

export function hasUnsafeCharacter(text: string): boolean {
    return Array.from(text).some(isUnsafeCharacter);
}

export function replaceUnsafeCharacters(text: string, replacement: string): string {
    return Array.from(text, (character) => (isUnsafeCharacter(character) ? replacement : character)).join("");
}

export function truncateCharacters(text: string, maxCharacters: number): string {
    return Array.from(text).slice(0, maxCharacters).join("");
}

export function countCharacters(text: string): number {
    return Array.from(text).length;
}
