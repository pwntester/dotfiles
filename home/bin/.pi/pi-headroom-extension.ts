import { githubCopilotOAuthProvider, getGitHubCopilotBaseUrl } from "@earendil-works/pi-ai/oauth";
import { GITHUB_COPILOT_MODELS } from "@earendil-works/pi-ai/providers/github-copilot.models";
import { OPENCODE_GO_MODELS } from "@earendil-works/pi-ai/providers/opencode-go.models";
import { OPENCODE_MODELS } from "@earendil-works/pi-ai/providers/opencode.models";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { basename } from "node:path";

const STATUS_KEY = "pi-headroom";
const DEFAULT_ROUTED_PROVIDERS = [
	"anthropic",
	"openai",
	"openai-codex",
	"github-copilot",
	"openrouter",
	"deepseek",
	"groq",
	"together",
	"fireworks",
	"cerebras",
	"xai",
	"huggingface",
	"moonshotai",
	"moonshotai-cn",
	"nvidia",
	"ant-ling",
	"xiaomi",
	"xiaomi-token-plan-ams",
	"xiaomi-token-plan-cn",
	"xiaomi-token-plan-sgp",
	"zai",
	"zai-coding-cn",
	"kimi-coding",
	"minimax",
	"minimax-cn",
	"vercel-ai-gateway",
	"opencode",
	"opencode-go",
] as const;

const SIMPLE_PROVIDER_UPSTREAMS = {
	"anthropic": { upstreamBaseUrl: "https://api.anthropic.com", proxyFamily: "anthropic" },
	"openai": { upstreamBaseUrl: "https://api.openai.com/v1", proxyFamily: "openai" },
	"openai-codex": { upstreamBaseUrl: "https://chatgpt.com/backend-api", proxyFamily: "openai" },
	"openrouter": { upstreamBaseUrl: "https://openrouter.ai/api/v1", proxyFamily: "openai" },
	"deepseek": { upstreamBaseUrl: "https://api.deepseek.com", proxyFamily: "openai" },
	"groq": { upstreamBaseUrl: "https://api.groq.com/openai/v1", proxyFamily: "openai" },
	"together": { upstreamBaseUrl: "https://api.together.ai/v1", proxyFamily: "openai" },
	"fireworks": { upstreamBaseUrl: "https://api.fireworks.ai/inference", proxyFamily: "openai" },
	"cerebras": { upstreamBaseUrl: "https://api.cerebras.ai/v1", proxyFamily: "openai" },
	"xai": { upstreamBaseUrl: "https://api.x.ai/v1", proxyFamily: "openai" },
	"huggingface": { upstreamBaseUrl: "https://router.huggingface.co/v1", proxyFamily: "openai" },
	"moonshotai": { upstreamBaseUrl: "https://api.moonshot.ai/v1", proxyFamily: "openai" },
	"moonshotai-cn": { upstreamBaseUrl: "https://api.moonshot.cn/v1", proxyFamily: "openai" },
	"nvidia": { upstreamBaseUrl: "https://integrate.api.nvidia.com/v1", proxyFamily: "openai" },
	"ant-ling": { upstreamBaseUrl: "https://api.ant-ling.com/v1", proxyFamily: "openai" },
	"xiaomi": { upstreamBaseUrl: "https://api.xiaomimimo.com/v1", proxyFamily: "openai" },
	"xiaomi-token-plan-ams": { upstreamBaseUrl: "https://token-plan-ams.xiaomimimo.com/v1", proxyFamily: "openai" },
	"xiaomi-token-plan-cn": { upstreamBaseUrl: "https://token-plan-cn.xiaomimimo.com/v1", proxyFamily: "openai" },
	"xiaomi-token-plan-sgp": { upstreamBaseUrl: "https://token-plan-sgp.xiaomimimo.com/v1", proxyFamily: "openai" },
	"zai": { upstreamBaseUrl: "https://api.z.ai/api/coding/paas/v4", proxyFamily: "openai" },
	"zai-coding-cn": { upstreamBaseUrl: "https://open.bigmodel.cn/api/coding/paas/v4", proxyFamily: "openai" },
	"kimi-coding": { upstreamBaseUrl: "https://api.kimi.com/coding", proxyFamily: "anthropic" },
	"minimax": { upstreamBaseUrl: "https://api.minimax.io/anthropic", proxyFamily: "anthropic" },
	"minimax-cn": { upstreamBaseUrl: "https://api.minimaxi.com/anthropic", proxyFamily: "anthropic" },
	"vercel-ai-gateway": { upstreamBaseUrl: "https://ai-gateway.vercel.sh", proxyFamily: "anthropic" },
} as const;

type ProxyRoutedApi = "anthropic-messages" | "openai-completions" | "openai-responses" | "openai-codex-responses";

type CatalogModel = {
	id: string;
	name: string;
	api: string;
	baseUrl: string;
	reasoning: boolean;
	thinkingLevelMap?: unknown;
	input: ("text" | "image")[];
	cost: unknown;
	contextWindow: number;
	maxTokens: number;
	headers?: Record<string, string>;
	compat?: unknown;
};

function trimTrailingSlash(value: string): string {
	return value.replace(/\/+$/, "");
}

function parseProviders(value: string | undefined): Set<string> {
	return new Set(
		(value ?? DEFAULT_ROUTED_PROVIDERS.join(","))
			.split(",")
			.map((entry) => entry.trim())
			.filter(Boolean),
	);
}

function projectName(cwd: string): string {
	const name = basename(cwd);
	return name.length > 0 ? name : "unknown";
}

function proxyBaseUrlForApi(api: string, proxyUrl: string, openAIBaseUrl: string): string | undefined {
	switch (api as ProxyRoutedApi) {
		case "anthropic-messages":
			return proxyUrl;
		case "openai-completions":
		case "openai-responses":
		case "openai-codex-responses":
			return openAIBaseUrl;
		default:
			return undefined;
	}
}

function isModelRouted(model: { baseUrl?: string } | undefined, proxyUrl: string, openAIBaseUrl: string): boolean {
	if (!model?.baseUrl) {
		return false;
	}

	const baseUrl = trimTrailingSlash(model.baseUrl);
	return baseUrl === proxyUrl || baseUrl === openAIBaseUrl;
}

function statusLine(proxyUrl: string, providers: Set<string>, modelText?: string, routed?: boolean): string {
	const providersText = [...providers].join(", ");
	if (!modelText) {
		return `pi-headroom active: ${providersText} -> ${proxyUrl}`;
	}

	return routed
		? `pi-headroom active: ${modelText} via ${proxyUrl}`
		: `pi-headroom active: ${modelText} not routed (providers: ${providersText})`;
}

function mapCatalogModels(
	catalog: Record<string, CatalogModel>,
	proxyUrl: string,
	openAIBaseUrl: string,
): Array<{
	id: string;
	name: string;
	api: string;
	baseUrl: string;
	reasoning: boolean;
	thinkingLevelMap?: unknown;
	input: ("text" | "image")[];
	cost: unknown;
	contextWindow: number;
	maxTokens: number;
	headers?: Record<string, string>;
	compat?: unknown;
}> {
	return Object.values(catalog).map((model) => ({
		id: model.id,
		name: model.name,
		api: model.api,
		baseUrl: proxyBaseUrlForApi(model.api, proxyUrl, openAIBaseUrl) ?? model.baseUrl,
		reasoning: model.reasoning,
		thinkingLevelMap: model.thinkingLevelMap,
		input: model.input,
		cost: model.cost,
		contextWindow: model.contextWindow,
		maxTokens: model.maxTokens,
		headers: model.headers,
		compat: model.compat,
	}));
}

function modelBaseUrlMap(catalog: Record<string, CatalogModel>): Map<string, string> {
	return new Map(Object.values(catalog).map((model) => [model.id, model.baseUrl]));
}

async function fetchProxyHealth(proxyHealthUrl: string, fallbackHealthUrl: string): Promise<string> {
	const urls = proxyHealthUrl === fallbackHealthUrl ? [proxyHealthUrl] : [proxyHealthUrl, fallbackHealthUrl];

	for (const url of urls) {
		const controller = new AbortController();
		const timeout = setTimeout(() => controller.abort(), 1_000);
		try {
			const response = await fetch(url, { signal: controller.signal });
			if (response.ok) {
				return `healthy (${url})`;
			}
			return `HTTP ${response.status} (${url})`;
		} catch (error) {
			if (url !== urls[urls.length - 1]) {
				continue;
			}
			return `${error instanceof Error ? error.message : String(error)} (${url})`;
		} finally {
			clearTimeout(timeout);
		}
	}

	return `unreachable (${proxyHealthUrl})`;
}

export default function (pi: ExtensionAPI) {
	const proxyUrl = trimTrailingSlash(process.env.PI_HEADROOM_PROXY_URL ?? "http://127.0.0.1:8787");
	const proxyHealthUrl = process.env.PI_HEADROOM_HEALTH_URL ?? `${proxyUrl}/readyz`;
	const fallbackHealthUrl = `${proxyUrl}/health`;
	const anthropicBaseUrl = trimTrailingSlash(process.env.PI_HEADROOM_ANTHROPIC_BASE_URL ?? proxyUrl);
	const openAIBaseUrl = trimTrailingSlash(process.env.PI_HEADROOM_OPENAI_BASE_URL ?? `${proxyUrl}/v1`);
	const routedProviders = parseProviders(process.env.PI_HEADROOM_PROVIDERS);
	const routedProviderList = [...routedProviders].join(", ");
	const githubCopilotModelBaseUrls = modelBaseUrlMap(GITHUB_COPILOT_MODELS as Record<string, CatalogModel>);
	const opencodeModelBaseUrls = modelBaseUrlMap(OPENCODE_MODELS as Record<string, CatalogModel>);
	const opencodeGoModelBaseUrls = modelBaseUrlMap(OPENCODE_GO_MODELS as Record<string, CatalogModel>);

	for (const [providerName, config] of Object.entries(SIMPLE_PROVIDER_UPSTREAMS)) {
		if (!routedProviders.has(providerName)) {
			continue;
		}

		pi.registerProvider(providerName, {
			baseUrl: config.proxyFamily === "anthropic" ? anthropicBaseUrl : openAIBaseUrl,
		});
	}

	if (routedProviders.has("github-copilot")) {
		pi.registerProvider("github-copilot", {
			baseUrl: openAIBaseUrl,
			apiKey: "$COPILOT_GITHUB_TOKEN",
			oauth: {
				name: githubCopilotOAuthProvider.name,
				login: githubCopilotOAuthProvider.login,
				refreshToken: githubCopilotOAuthProvider.refreshToken,
				getApiKey: githubCopilotOAuthProvider.getApiKey,
				modifyModels: (models, credentials) => {
					const filtered = githubCopilotOAuthProvider.modifyModels
						? githubCopilotOAuthProvider.modifyModels(models, credentials)
						: models;
					return filtered.map((model) => ({
						...model,
						baseUrl: proxyBaseUrlForApi(model.api, anthropicBaseUrl, openAIBaseUrl) ?? model.baseUrl,
					}));
				},
			},
			models: mapCatalogModels(GITHUB_COPILOT_MODELS as Record<string, CatalogModel>, anthropicBaseUrl, openAIBaseUrl),
		});
	}

	if (routedProviders.has("opencode")) {
		pi.registerProvider("opencode", {
			baseUrl: openAIBaseUrl,
			apiKey: "$OPENCODE_API_KEY",
			models: mapCatalogModels(OPENCODE_MODELS as Record<string, CatalogModel>, anthropicBaseUrl, openAIBaseUrl),
		});
	}

	if (routedProviders.has("opencode-go")) {
		pi.registerProvider("opencode-go", {
			baseUrl: openAIBaseUrl,
			apiKey: "$OPENCODE_API_KEY",
			models: mapCatalogModels(OPENCODE_GO_MODELS as Record<string, CatalogModel>, anthropicBaseUrl, openAIBaseUrl),
		});
	}

	const upstreamBaseUrlForModel = async (provider: string | undefined, modelId: string | undefined, getApiKey: () => Promise<string | undefined>) => {
		if (!provider || !modelId) {
			return undefined;
		}

		if (provider === "github-copilot") {
			const apiKey = await getApiKey();
			return getGitHubCopilotBaseUrl(apiKey);
		}

		if (provider === "opencode") {
			return opencodeModelBaseUrls.get(modelId);
		}

		if (provider === "opencode-go") {
			return opencodeGoModelBaseUrls.get(modelId);
		}

		return SIMPLE_PROVIDER_UPSTREAMS[provider as keyof typeof SIMPLE_PROVIDER_UPSTREAMS]?.upstreamBaseUrl;
	};

	pi.on("session_start", async (_event, ctx) => {
		ctx.ui.setStatus(STATUS_KEY, statusLine(proxyUrl, routedProviders));
		const health = await fetchProxyHealth(proxyHealthUrl, fallbackHealthUrl);
		if (!health.startsWith("healthy")) {
			ctx.ui.notify(`pi-headroom: proxy check failed: ${health}`, "warning");
		}
	});

	pi.on("model_select", async (event, ctx) => {
		const modelText = `${event.model.provider}/${event.model.id}`;
		const routed = isModelRouted(event.model, anthropicBaseUrl, openAIBaseUrl);
		ctx.ui.setStatus(STATUS_KEY, statusLine(proxyUrl, routedProviders, modelText, routed));
		if (!routed) {
			ctx.ui.notify(
				`pi-headroom: ${modelText} is not routed. Routed providers: ${routedProviderList}`,
				"warning",
			);
		}
	});

	pi.on("before_provider_headers", async (event, ctx) => {
		if (!isModelRouted(ctx.model, anthropicBaseUrl, openAIBaseUrl)) {
			return;
		}

		event.headers["x-headroom-project"] = encodeURIComponent(projectName(ctx.cwd));
		event.headers["x-headroom-stack"] = "pi";

		const upstreamBaseUrl = await upstreamBaseUrlForModel(
			ctx.model?.provider,
			ctx.model?.id,
			() => (ctx.model ? ctx.modelRegistry.getApiKeyForProvider(ctx.model.provider) : Promise.resolve(undefined)),
		);
		if (upstreamBaseUrl) {
			event.headers["x-headroom-base-url"] = upstreamBaseUrl;
		}
	});

	pi.registerCommand("headroom-status", {
		description: "Show pi-headroom proxy and routing status",
		handler: async (_args, ctx) => {
			const currentModel = ctx.model ? `${ctx.model.provider}/${ctx.model.id}` : "(none)";
			const health = await fetchProxyHealth(proxyHealthUrl, fallbackHealthUrl);
			const routed = isModelRouted(ctx.model, anthropicBaseUrl, openAIBaseUrl) ? "yes" : "no";
			const upstreamBaseUrl = await upstreamBaseUrlForModel(
				ctx.model?.provider,
				ctx.model?.id,
				() => (ctx.model ? ctx.modelRegistry.getApiKeyForProvider(ctx.model.provider) : Promise.resolve(undefined)),
			);
			ctx.ui.notify(
				[
					"pi-headroom status",
					`proxy: ${proxyUrl}`,
					`health: ${health}`,
					`routed providers: ${routedProviderList}`,
					`current model: ${currentModel}`,
					`current model routed: ${routed}`,
					`current upstream: ${upstreamBaseUrl ?? "(none)"}`,
					`project header: ${encodeURIComponent(projectName(ctx.cwd))}`,
					`mode: ${process.env.PI_HEADROOM_MODE ?? "(unset)"}`,
					`lossless: ${process.env.PI_HEADROOM_LOSSLESS ?? "(unset)"}`,
					`started by wrapper: ${process.env.PI_HEADROOM_PROXY_STARTED_BY_WRAPPER ?? "0"}`,
					`proxy log file: ${process.env.PI_HEADROOM_PROXY_LOG_FILE ?? "(unset)"}`,
				].join("\n"),
				"info",
			);
		},
	});
}
