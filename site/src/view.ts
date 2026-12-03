import type { RouteSummary } from "./api";
import { currentLanguage, setLanguage, t, type Language } from "./i18n";
import { formatAge, formatDistance, type RoutePreview } from "./routeSummary";
import { maxRouteNameLength, slotLabel } from "./slots";

const pairingInputLength = 8;
const gpxAccept = ".gpx,application/gpx+xml,text/xml,application/xml";

export type SlotHandlers = { onFile: (slot: number, file: File) => void; onRemove: (slot: number) => Promise<void> };
export type PreviewHandlers = {
    onSend: (name: string) => Promise<void>;
    onCancel: () => void;
    // Só quando a busca dos nomes de rua falhou: tenta de novo sem perder o nome digitado.
    onRetryStreets?: (name: string) => Promise<void>;
};

export function element<Tag extends keyof HTMLElementTagNameMap>(
    tag: Tag,
    text = "",
    className = "",
): HTMLElementTagNameMap[Tag] {
    const node = document.createElement(tag);
    node.textContent = text;
    node.className = className;

    return node;
}

function button(text: string, onClick: () => void | Promise<void>, className = ""): HTMLButtonElement {
    const node = element("button", text, className);
    node.type = "button";
    node.addEventListener("click", () => {
        node.disabled = true;
        void Promise.resolve(onClick()).finally(() => {
            node.disabled = false;
        });
    });

    return node;
}

export function renderPairingForm(onSubmit: (code: string) => Promise<void>): HTMLElement {
    const form = element("form", "", "card");
    const label = element("label", t("pairingCode"));
    const input = element("input");
    input.type = "text";
    input.autocomplete = "off";

    input.autocapitalize = "characters";
    input.spellcheck = false;
    input.maxLength = pairingInputLength;
    input.required = true;
    label.append(input);

    const hint = element("p", t("pairingHint"), "meta");
    const submit = element("button", t("pairingSubmit"));
    submit.type = "submit";
    form.append(label, hint, submit);

    form.addEventListener("submit", (event) => {
        event.preventDefault();
        submit.disabled = true;
        void onSubmit(input.value).finally(() => {
            submit.disabled = false;
        });
    });

    return form;
}

function slotMeta(summary: RouteSummary | null, now: number): string {
    if (summary === null) {
        return t("slotEmpty");
    }

    const distance = summary.meters === undefined ? "" : ` · ${formatDistance(summary.meters)}`;

    return `${summary.name}${distance} · ${formatAge(summary.updatedAt, now)}`;
}

function fileButton(slot: number, label: string, onFile: SlotHandlers["onFile"]): HTMLElement[] {
    const picker = element("input");
    picker.type = "file";
    picker.accept = gpxAccept;
    picker.hidden = true;
    picker.addEventListener("change", () => {
        const file = picker.files?.[0];
        picker.value = "";

        if (file !== undefined) {
            onFile(slot, file);
        }
    });

    return [picker, button(label, () => picker.click())];
}

function slotCard(index: number, summary: RouteSummary | null, now: number, handlers: SlotHandlers): HTMLElement {
    const slot = index + 1;
    const card = element("section", "", "card");
    card.append(element("h2", slotLabel(index)), element("p", slotMeta(summary, now), "meta"));
    card.append(...fileButton(slot, summary === null ? t("uploadGpx") : t("replaceGpx"), handlers.onFile));

    if (summary !== null) {
        card.append(button(t("remove"), () => handlers.onRemove(slot), "danger"));
    }

    return card;
}

export function renderSlots(summaries: Array<RouteSummary | null>, now: number, handlers: SlotHandlers): HTMLElement {
    const list = element("div");
    list.append(...summaries.map((summary, index) => slotCard(index, summary, now, handlers)));

    return list;
}

function maneuverList(preview: RoutePreview): HTMLElement {
    const list = element("ol");
    list.append(
        ...preview.maneuvers.map((maneuver) =>
            element("li", t("maneuverEntry", { distance: maneuver.distance, label: maneuver.label })),
        ),
    );

    return list;
}

export function renderPreview(
    slot: number,
    suggestedName: string,
    preview: RoutePreview,
    handlers: PreviewHandlers,
): HTMLElement {
    const card = element("section", "", "card");
    const summary = t("previewSummary", {
        distance: preview.distance,
        turns: preview.maneuvers.length,
        bytes: preview.bytes,
    });
    const label = element("label", t("nameLabel"));
    const input = element("input");
    input.type = "text";
    input.value = suggestedName;
    input.maxLength = maxRouteNameLength;
    label.append(input);

    card.append(element("h2", t("sendTo", { slot: slotLabel(slot - 1) })), element("p", summary, "meta"), label);
    card.append(
        maneuverList(preview),
        button(t("send"), () => handlers.onSend(input.value)),
    );

    if (handlers.onRetryStreets !== undefined) {
        const retry = handlers.onRetryStreets;
        card.append(button(t("retryStreets"), () => retry(input.value)));
    }

    card.append(button(t("cancel"), handlers.onCancel));

    return card;
}

const languageChoices: Array<[Language, string]> = [
    ["en", "EN"],
    ["pt-BR", "PT"],
];

// Trocar o idioma guarda a escolha e recarrega a página: o texto todo vem de novo, sem redesenhar tela por tela.
export function renderLanguageSwitcher(): HTMLElement {
    const group = element("div", "", "languages");
    group.append(
        ...languageChoices.map(([language, label]) => {
            const choice = element("button", label, language === currentLanguage() ? "chosen" : "");
            choice.type = "button";
            choice.lang = language;
            choice.addEventListener("click", () => {
                setLanguage(language);
                location.reload();
            });

            return choice;
        }),
    );

    return group;
}
