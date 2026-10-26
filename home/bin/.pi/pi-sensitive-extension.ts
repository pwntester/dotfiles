import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { unlink } from "node:fs/promises";

const STATUS_KEY = "pi-sensitive";
const TEMP_PATH_PATTERN = /\/(?:private\/)?(?:var\/folders\/[^\s"'`]+\/T|tmp|private\/tmp)\/(?:pi-bash-[A-Za-z0-9]+\.log|pi-clipboard-[A-Za-z0-9-]+\.(?:png|jpg|jpeg|gif|webp)|pi-wsl-clip-[A-Za-z0-9-]+\.png|session\.html)(?=$|[\s\])}"'`.,:;])/g;
const observedPaths = new Set<string>();
const deletedPaths = new Set<string>();
const pendingPaths = new Set<string>();

function isXbowBmMcpCall(input: unknown): boolean {
	if (!input || typeof input !== "object") {
		return false;
	}

	const maybe = input as { server?: unknown; tool?: unknown };
	return maybe.server === "xbow-bm" || (typeof maybe.tool === "string" && maybe.tool.startsWith("xbow_bm_"));
}

function normalizePath(path: string): string {
	return path.replace(/[\])}"'`.,:;]+$/g, "");
}

function extractTempPaths(text: string): string[] {
	return [...text.matchAll(TEMP_PATH_PATTERN)].map((match) => normalizePath(match[0]));
}

function sanitizeText(text: string): { text: string; paths: string[]; changed: boolean } {
	const paths = extractTempPaths(text);
	if (paths.length === 0) {
		return { text, paths: [], changed: false };
	}

	let next = text;
	for (const path of paths) {
		next = next.split(path).join("[pi-sensitive scrubbed temp path]");
	}

	return { text: next, paths, changed: next !== text };
}

async function deleteTrackedPath(path: string): Promise<void> {
	observedPaths.add(path);
	pendingPaths.add(path);
	try {
		await unlink(path);
		deletedPaths.add(path);
	} catch (error) {
		const code = (error as NodeJS.ErrnoException).code;
		if (code !== "ENOENT") {
			return;
		}
	} finally {
		pendingPaths.delete(path);
	}
}

async function deleteTrackedPaths(paths: Iterable<string>): Promise<void> {
	await Promise.all([...new Set([...paths].filter(Boolean))].map(deleteTrackedPath));
}

function blockedSessionMessage(command: string): string {
	return `/${command} is disabled in pi-sensitive. This wrapper runs pi with --no-session and RAM-backed TMPDIR/session storage. Restart pi-sensitive for a fresh session instead of replacing sessions in-process.`;
}

export default function (pi: ExtensionAPI) {
	pi.on("session_start", async (_event, ctx) => {
		ctx.ui.setStatus(
			STATUS_KEY,
			"pi-sensitive active: in-memory session, RAM-backed temp files, xbow-bm temp-path scrubbing enabled"
		);
	});

	pi.on("session_shutdown", async () => {
		await deleteTrackedPaths(observedPaths);
	});

	pi.registerCommand("sensitive-status", {
		description: "Show pi-sensitive cleanup status",
		handler: async (_args, ctx) => {
			ctx.ui.notify(
				[
					"pi-sensitive status",
					`deleted temp paths: ${deletedPaths.size}`,
					`pending deletions: ${pendingPaths.size}`,
					`TMPDIR: ${process.env.TMPDIR ?? "(unset)"}`,
					`session dir: ${process.env.PI_CODING_AGENT_SESSION_DIR ?? "(unset)"}`,
				].join("\n"),
				"info"
			);
		},
	});

	pi.on("session_before_switch", async (event, ctx) => {
		ctx.ui.notify(blockedSessionMessage(event.reason), "warning");
		return { cancel: true };
	});

	pi.on("session_before_fork", async (_event, ctx) => {
		ctx.ui.notify(
			"/fork and /clone are disabled in pi-sensitive. Restart pi-sensitive for a fresh ephemeral session instead.",
			"warning"
		);
		return { cancel: true };
	});

	pi.on("tool_result", async (event) => {
		if (event.toolName !== "mcp" || !isXbowBmMcpCall(event.input)) {
			return;
		}

		const paths = new Set<string>();
		let changed = false;
		const content = event.content.map((block) => {
			if (block.type !== "text") {
				return block;
			}

			const sanitized = sanitizeText(block.text);
			for (const path of sanitized.paths) {
				paths.add(path);
			}
			changed ||= sanitized.changed;
			return sanitized.changed ? { ...block, text: sanitized.text } : block;
		});

		await deleteTrackedPaths(paths);
		if (changed) {
			return { content };
		}
	});
}
