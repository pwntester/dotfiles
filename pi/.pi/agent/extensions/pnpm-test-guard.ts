import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const BLOCK_REASON =
	"Blocked `pnpm test`: it often starts watch mode and never returns. Use a non-watch test command instead.";

function stripQuotedText(command: string): string {
	let result = "";
	let quote: '"' | "'" | "`" | undefined;
	let escaped = false;

	for (const char of command) {
		if (escaped) {
			escaped = false;
			result += quote ? " " : char;
			continue;
		}

		if (char === "\\") {
			escaped = true;
			result += quote ? " " : char;
			continue;
		}

		if (quote) {
			if (char === quote) {
				quote = undefined;
			}
			result += " ";
			continue;
		}

		if (char === '"' || char === "'" || char === "`") {
			quote = char;
			result += " ";
			continue;
		}

		result += char;
	}

	return result;
}

const PNPM_OPTIONS_WITH_VALUE = new Set(["-C", "--dir", "-F", "--filter", "--config"]);

function segmentHasBlockedPnpmTest(segment: string): boolean {
	const tokens = segment.trim().split(/\s+/).filter(Boolean);
	if (tokens.length === 0) {
		return false;
	}

	let index = 0;
	while (/^[A-Za-z_][A-Za-z0-9_]*=.*/.test(tokens[index] ?? "")) {
		index += 1;
	}

	if (tokens[index] !== "pnpm") {
		return false;
	}
	index += 1;

	while (index < tokens.length) {
		const token = tokens[index];
		if (token === "test") {
			return true;
		}

		if (!token.startsWith("-")) {
			return false;
		}

		if (PNPM_OPTIONS_WITH_VALUE.has(token)) {
			index += 2;
			continue;
		}

		if (
			token.startsWith("--dir=") ||
			token.startsWith("--filter=") ||
			token.startsWith("--config=") ||
			(token.startsWith("-C") && token.length > 2) ||
			(token.startsWith("-F") && token.length > 2)
		) {
			index += 1;
			continue;
		}

		index += 1;
	}

	return false;
}

function hasBlockedPnpmTest(command: string): boolean {
	const sanitized = stripQuotedText(command);
	return sanitized.split(/[;\n|&()]+/).some(segmentHasBlockedPnpmTest);
}

export default function (pi: ExtensionAPI) {
	pi.on("tool_call", async (event) => {
		if (event.toolName !== "bash") {
			return;
		}

		const command = String(event.input.command ?? "");
		if (!hasBlockedPnpmTest(command)) {
			return;
		}

		return { block: true, reason: BLOCK_REASON };
	});

	pi.on("user_bash", async (event, ctx) => {
		if (!hasBlockedPnpmTest(event.command)) {
			return;
		}

		ctx.ui.notify(BLOCK_REASON, "warning");
		return {
			result: {
				output: BLOCK_REASON,
				exitCode: 1,
				cancelled: false,
				truncated: false,
			},
		};
	});
}
