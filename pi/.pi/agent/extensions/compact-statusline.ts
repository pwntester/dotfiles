type ExtensionAPI = import("@earendil-works/pi-coding-agent").ExtensionAPI;
type ExtensionContext = import("@earendil-works/pi-coding-agent").ExtensionContext;
type PiTuiModule = typeof import("@earendil-works/pi-tui");

async function loadPiTui(): Promise<PiTuiModule> {
	try {
		return await import("@earendil-works/pi-tui");
	} catch {
		return (await import("@mariozechner/pi-tui")) as PiTuiModule;
	}
}

function formatTokens(count: number): string {
	if (count < 1_000) return `${count}`;
	if (count < 10_000) return `${(count / 1_000).toFixed(1)}k`;
	if (count < 1_000_000) return `${Math.round(count / 1_000)}k`;
	if (count < 10_000_000) return `${(count / 1_000_000).toFixed(1)}M`;
	return `${Math.round(count / 1_000_000)}M`;
}

function compactPath(cwd: string): string {
	const home = process.env.HOME || process.env.USERPROFILE;
	return home && cwd.startsWith(home) ? `~${cwd.slice(home.length)}` : cwd;
}

function sanitizeStatusText(text: string): string {
	return text
		.replace(/[\r\n\t]/g, " ")
		.replace(/ +/g, " ")
		.trim();
}

function sortStatusEntries(entries: Array<[string, string]>): Array<[string, string]> {
	const score = (key: string): number => {
		const lower = key.toLowerCase();
		if (lower.includes("scheduler")) return 0;
		if (lower.includes("notif")) return 1;
		return 2;
	};

	return [...entries].sort((a, b) => {
		const diff = score(a[0]) - score(b[0]);
		return diff !== 0 ? diff : a[0].localeCompare(b[0]);
	});
}

export default async function (pi: ExtensionAPI) {
	const { truncateToWidth, visibleWidth } = await loadPiTui();
	let enabled = true;

	const applyFooter = (ctx: ExtensionContext) => {
		if (!enabled) {
			ctx.ui.setFooter(undefined);
			return;
		}

		ctx.ui.setFooter((_tui, theme, footerData) => ({
			invalidate() {},
			render(width: number): string[] {
				const safeWidth = Math.max(1, width);
				const divider = theme.fg("borderMuted", " │ ");
				const ellipsis = theme.fg("dim", "…");

				const pathText = theme.fg("accent", compactPath(ctx.sessionManager.getCwd()));

				const modelText = ctx.model
					? theme.fg("muted", ctx.model.provider) +
					  theme.fg("borderMuted", "/") +
					  theme.fg("text", ctx.model.id)
					: theme.fg("warning", "no-model");

				const usage = ctx.getContextUsage();
				const contextWindow = usage?.contextWindow ?? ctx.model?.contextWindow ?? 0;
				const percent = usage?.percent;
				const contextValue =
					percent === null || percent === undefined
						? `?/${formatTokens(contextWindow)}`
						: `${percent.toFixed(1)}%/${formatTokens(contextWindow)}`;
				const contextColor: "error" | "warning" | "dim" =
					percent !== null && percent !== undefined && percent > 90
						? "error"
						: percent !== null && percent !== undefined && percent > 70
							? "warning"
							: "dim";
				const contextText = theme.fg("muted", "ctx ") + theme.fg(contextColor, contextValue);

				let left = [pathText, modelText, contextText].join(divider);

				const statuses = sortStatusEntries(Array.from(footerData.getExtensionStatuses().entries()))
					.map(([, text]) => sanitizeStatusText(text))
					.filter(Boolean);
				let right = statuses.join(theme.fg("dim", "  •  "));

				if (!right) {
					return [truncateToWidth(left, safeWidth, ellipsis)];
				}

				const gap = 1;
				const minLeft = Math.max(18, Math.floor(safeWidth * 0.35));
				const preferredRight = Math.max(12, safeWidth - minLeft - gap);
				const maxRight = Math.max(1, Math.min(preferredRight, safeWidth - gap));

				if (visibleWidth(right) > maxRight) {
					right = truncateToWidth(right, maxRight, ellipsis);
				}

				const availableLeft = Math.max(1, safeWidth - visibleWidth(right) - gap);
				if (visibleWidth(left) > availableLeft) {
					left = truncateToWidth(left, availableLeft, ellipsis);
				}

				const padding = " ".repeat(Math.max(gap, safeWidth - visibleWidth(left) - visibleWidth(right)));
				return [truncateToWidth(left + padding + right, safeWidth, ellipsis)];
			},
		}));
	};

	pi.on("session_start", async (_event, ctx) => {
		applyFooter(ctx);
	});

	pi.on("model_select", async (_event, ctx) => {
		applyFooter(ctx);
	});

	pi.registerCommand("compact-statusline", {
		description: "Toggle the compact single-line status footer",
		handler: async (_args, ctx) => {
			enabled = !enabled;
			applyFooter(ctx);
			ctx.ui.notify(enabled ? "Compact status line enabled" : "Default footer restored", "info");
		},
	});
}
