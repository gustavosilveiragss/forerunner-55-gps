const base64Pattern = /^(?:[A-Za-z0-9+/]{4})*(?:[A-Za-z0-9+/]{2}==|[A-Za-z0-9+/]{3}=)?$/;

export function bytesToBase64(bytes: Uint8Array): string {
    return btoa(Array.from(bytes, (byte) => String.fromCharCode(byte)).join(""));
}

export function base64ToBytes(text: string): Uint8Array {
    if (!base64Pattern.test(text)) {
        throw new Error("base64 invalido");
    }

    return Uint8Array.from(atob(text), (character) => character.charCodeAt(0));
}
