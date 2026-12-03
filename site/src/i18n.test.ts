import { afterEach, describe, expect, it } from "vitest";
import { currentLanguage, formatNumber, initLanguage, setLanguage, t } from "./i18n";

function fakeStorage(initial: Record<string, string> = {}): Storage {
    const values = new Map(Object.entries(initial));

    return {
        getItem: (key: string) => values.get(key) ?? null,
        setItem: (key: string, value: string) => void values.set(key, value),
    } as unknown as Storage;
}

function installStorage(value: unknown): void {
    Object.defineProperty(globalThis, "localStorage", { value, configurable: true });
}

describe("i18n", () => {
    afterEach(() => {
        Reflect.deleteProperty(globalThis, "localStorage");
        setLanguage("en");
    });

    it("começa em inglês e troca para português", () => {
        expect(t("send")).toBe("Send");

        setLanguage("pt-BR");

        expect(currentLanguage()).toBe("pt-BR");
        expect(t("send")).toBe("Enviar");
    });

    it("preenche os valores e deixa a marca quando falta um", () => {
        expect(t("sendTo", { slot: "Route 2" })).toBe("Send to Route 2");
        expect(t("sendTo")).toBe("Send to {slot}");
    });
});

describe("i18n com armazenamento", () => {
    afterEach(() => {
        Reflect.deleteProperty(globalThis, "localStorage");
        setLanguage("en");
    });

    it("guarda a escolha e volta a ela no próximo carregamento", () => {
        const storage = fakeStorage();
        installStorage(storage);

        setLanguage("pt-BR");
        setLanguage("en");
        setLanguage("pt-BR");
        initLanguage();

        expect(storage.getItem("language")).toBe("pt-BR");
        expect(currentLanguage()).toBe("pt-BR");
    });

    it("ignora valor guardado que não é um idioma conhecido", () => {
        installStorage(fakeStorage({ language: "fr" }));
        setLanguage("pt-BR");
        installStorage(fakeStorage({ language: "fr" }));

        initLanguage();

        expect(currentLanguage()).toBe("en");
    });

    it("segue em frente quando o armazenamento recusa a leitura", () => {
        const blocked = (): never => {
            throw new Error("bloqueado");
        };

        installStorage({ getItem: blocked, setItem: blocked });

        expect(() => initLanguage()).not.toThrow();
        expect(() => setLanguage("pt-BR")).not.toThrow();
        expect(currentLanguage()).toBe("pt-BR");
    });

    it("tem as mesmas mensagens nos dois idiomas", () => {
        setLanguage("pt-BR");

        expect(t("kindUTurn")).toBe("Retorno");
        expect(formatNumber(1.5, 1)).toBe("1,5");
        setLanguage("en");
        expect(formatNumber(1.5, 1)).toBe("1.5");
    });
});
