type ExtensionAPI = import("@earendil-works/pi-coding-agent").ExtensionAPI;
type ExtensionContext = import("@earendil-works/pi-coding-agent").ExtensionContext;

type AssistantTextMessage = {
	role?: string;
	content?: Array<{ type?: string; text?: string }>;
};

import { createHash } from "node:crypto";
import { mkdir, writeFile } from "node:fs/promises";
import { resolve, join } from "node:path";

const PROJECT_CACHE_DIR = ".pi/tmp";
const PROJECT_LATEST_FILE = "last-response.md";
const SHORTCUT = "ctrl+shift+l";

function shellQuote(value: string): string {
	return `'${value.replace(/'/g, `'"'"'`)}'`;
}

function getSessionSlug(ctx: ExtensionContext): string {
	const sessionFile = ctx.sessionManager.getSessionFile?.();
	const seed = sessionFile ?? `${ctx.cwd}:ephemeral`;
	return createHash("sha1").update(seed).digest("hex").slice(0, 12);
}

function getPaths(ctx: ExtensionContext): {
	dir: string;
	latest: string;
	session: string;
} {
	const dir = resolve(ctx.cwd, PROJECT_CACHE_DIR);
	const sessionSlug = getSessionSlug(ctx);
	return {
		dir,
		latest: join(dir, PROJECT_LATEST_FILE),
		session: join(dir, `last-response.${sessionSlug}.md`),
	};
}

function normalizeText(text: string): string {
	return text.endsWith("\n") ? text : `${text}\n`;
}

function extractAssistantText(message: unknown): string | undefined {
	if (!message || typeof message !== "object") return undefined;
	const assistantMessage = message as AssistantTextMessage;
	if (assistantMessage.role !== "assistant") return undefined;

	const text = (assistantMessage.content ?? [])
		.filter((part): part is { type: "text"; text: string } => part.type === "text" && typeof part.text === "string")
		.map((part) => part.text)
		.join("\n")
		.trim();

	return text || undefined;
}

function getLastAssistantText(ctx: ExtensionContext): string | undefined {
	const branch = ctx.sessionManager.getBranch();
	for (let i = branch.length - 1; i >= 0; i--) {
		const entry = branch[i];
		if (entry.type !== "message") continue;
		const text = extractAssistantText(entry.message);
		if (text) return text;
	}
	return undefined;
}

async function persistLastResponse(ctx: ExtensionContext, text: string): Promise<{
	latest: string;
	session: string;
}> {
	const paths = getPaths(ctx);
	const content = normalizeText(text);

	await mkdir(paths.dir, { recursive: true });
	await Promise.all([
		writeFile(paths.latest, content, "utf8"),
		writeFile(paths.session, content, "utf8"),
	]);

	return { latest: paths.latest, session: paths.session };
}

async function syncLastResponse(ctx: ExtensionContext): Promise<{ latest: string; session: string } | undefined> {
	const text = getLastAssistantText(ctx);
	if (!text) return undefined;
	return persistLastResponse(ctx, text);
}

function popupScriptPath(): string {
	const home = process.env.HOME ?? process.env.USERPROFILE;
	return home ? resolve(home, ".local/bin/pi-last-response-popup") : "pi-last-response-popup";
}

async function openInTmuxPopup(pi: ExtensionAPI, ctx: ExtensionContext, file: string): Promise<void> {
	await pi.exec(
		"tmux",
		[
			"display-popup",
			"-E",
			"-T",
			"Pi last response",
			"-w",
			"90%",
			"-h",
			"90%",
			"-d",
			ctx.cwd,
			`${shellQuote(popupScriptPath())} ${shellQuote(file)}`,
		],
	);
}

function popupBindingHint(ctx: ExtensionContext): string {
	return `tmux bind-key L display-popup -E -T 'Pi last response' -w 90% -h 90% -d '${ctx.cwd.replace(/'/g, "'\\''")}' '~/.local/bin/pi-last-response-popup'`;
}

export default function (pi: ExtensionAPI) {
	const openLastResponse = async (ctx: ExtensionContext): Promise<void> => {
		const text = getLastAssistantText(ctx);
		if (!text) {
			ctx.ui.notify("No assistant response captured yet", "warning");
			return;
		}

		let paths: { latest: string; session: string };
		try {
			paths = await persistLastResponse(ctx, text);
		} catch (error) {
			ctx.ui.notify(
				`Failed to write last response: ${error instanceof Error ? error.message : String(error)}`,
				"error",
			);
			return;
		}

		if (!process.env.TMUX) {
			ctx.ui.notify(`Last response written to ${paths.session}`, "info");
			return;
		}

		try {
			await openInTmuxPopup(pi, ctx, paths.session);
		} catch (error) {
			ctx.ui.notify(
				`Failed to open tmux popup: ${error instanceof Error ? error.message : String(error)}`,
				"error",
			);
			ctx.ui.notify(`Open manually: ${paths.session}`, "info");
		}
	};

	pi.on("session_start", async (_event, ctx) => {
		try {
			await syncLastResponse(ctx);
		} catch {
			// Ignore sync failures on startup; /last will report concrete errors.
		}
	});

	pi.on("message_end", async (event, ctx) => {
		const text = extractAssistantText(event.message);
		if (!text) return;

		try {
			await persistLastResponse(ctx, text);
		} catch (error) {
			ctx.ui.notify(
				`Failed to write last response: ${error instanceof Error ? error.message : String(error)}`,
				"error",
			);
		}
	});

	pi.registerCommand("last", {
		description: "Open the last assistant response in a tmux popup (nvim)",
		handler: async (_args, ctx) => {
			await openLastResponse(ctx);
		},
	});

	pi.registerCommand("last-path", {
		description: "Show the file paths used for the captured last assistant response",
		handler: async (_args, ctx) => {
			const paths = getPaths(ctx);
			ctx.ui.notify(`latest: ${paths.latest}`, "info");
			ctx.ui.notify(`session: ${paths.session}`, "info");
			if (!process.env.TMUX) {
				ctx.ui.notify("tmux not detected; /last only writes the file", "warning");
				return;
			}
			ctx.ui.notify(`Suggested tmux bind: ${popupBindingHint(ctx)}`, "info");
		},
	});

	pi.registerShortcut(SHORTCUT, {
		description: "Open the last assistant response in a tmux popup",
		handler: async (ctx) => {
			await openLastResponse(ctx);
		},
	});
}
