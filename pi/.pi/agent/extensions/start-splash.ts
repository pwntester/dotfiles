import { homedir } from "node:os";
import { join } from "node:path";

type ExtensionAPI = import("@earendil-works/pi-coding-agent").ExtensionAPI;
type ExtensionContext = import("@earendil-works/pi-coding-agent").ExtensionContext;
type Theme = import("@earendil-works/pi-coding-agent").Theme;
type PiCodingAgentModule = typeof import("@earendil-works/pi-coding-agent");
type PiTuiModule = typeof import("@earendil-works/pi-tui");

const SPLASH_PATH = join(homedir(), ".config", "nvim", "ascii", "thisisfine.sh");
const TOP_MARGIN_LINES = 4;

async function loadPiRuntime(): Promise<{ agent: PiCodingAgentModule; tui: PiTuiModule }> {
	const [agent, tui] = await Promise.all([
		import("@earendil-works/pi-coding-agent").catch(
			async () => (await import("@mariozechner/pi-coding-agent")) as PiCodingAgentModule,
		),
		import("@earendil-works/pi-tui").catch(
			async () => (await import("@mariozechner/pi-tui")) as PiTuiModule,
		),
	]);
	return { agent, tui };
}

export default async function (pi: ExtensionAPI) {
	const { agent, tui } = await loadPiRuntime();
	const { VERSION } = agent;
	const { truncateToWidth, visibleWidth } = tui;

	function centerLine(line: string, width: number): string {
		const contentWidth = visibleWidth(line);
		if (contentWidth >= width) return truncateToWidth(line, width, "");
		const padding = Math.max(0, Math.floor((width - contentWidth) / 2));
		return " ".repeat(padding) + line;
	}

	function createSplashHeader(artwork: string[]) {
		return (_tui: unknown, theme: Theme) => ({
			render(width: number): string[] {
				const version = theme.fg("dim", `v${VERSION}`);
				return [
					...Array<string>(TOP_MARGIN_LINES).fill(""),
					...artwork.map((line) => centerLine(line, width)),
					"",
					centerLine(version, width),
					"",
				];
			},
			invalidate() {},
		});
	}

	async function showSplash(ctx: ExtensionContext): Promise<boolean> {
		if (ctx.mode !== "tui") return false;
		try {
			// Capture once per load, not per render, preserving the script's ANSI colours.
			const result = await pi.exec("sh", [SPLASH_PATH], { timeout: 1000 });
			if (result.killed || result.code !== 0 || !result.stdout.trim()) {
				throw new Error(result.stderr.trim() || "Splash script failed or produced no output");
			}
			ctx.ui.setHeader(createSplashHeader(result.stdout.trimEnd().split(/\r?\n/)));
			return true;
		} catch (error) {
			ctx.ui.setHeader(undefined);
			const message = error instanceof Error ? error.message : String(error);
			ctx.ui.notify(`Could not load splash; using built-in header: ${message}`, "warning");
			return false;
		}
	}

	pi.on("session_start", async (_event, ctx) => {
		await showSplash(ctx);
	});

	pi.registerCommand("builtin-header", {
		description: "Restore the built-in startup header",
		handler: async (_args, ctx) => {
			ctx.ui.setHeader(undefined);
			ctx.ui.notify("Built-in header restored", "info");
		},
	});

	pi.registerCommand("splash-header", {
		description: "Reload the This Is Fine splash header",
		handler: async (_args, ctx) => {
			if (await showSplash(ctx)) {
				ctx.ui.notify("This Is Fine splash header restored", "info");
			}
		},
	});
}
