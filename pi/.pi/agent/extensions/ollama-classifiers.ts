import { createProvider, type ClassifierModel } from "@earendil-works/pi-ai";
import { builtinProviders } from "@earendil-works/pi-ai/providers/all";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

/**
 * models.json currently only creates chat models. A native provider adds classifiers
 * while preserving that file's Ollama chat models, endpoint, and dummy API key.
 */
export default function (pi: ExtensionAPI) {
  // The provider entrypoint is supported by Pi's extension import aliases;
  // importing the System One API subpath directly is not.
  const classify = builtinProviders().find(({ id }) => id === "typesafe")?.classify;
  if (!classify) throw new Error("Pi's built-in System One classifier is unavailable");

  pi.registerProvider(
    createProvider({
      id: "ollama",
      name: "Ollama",
      auth: {}, // Pi overlays the existing Ollama credentials from models.json.
      classifiers: { "typesafe-system-one": { classify } },
      models: [
        { id: "tev1:0.8b", name: "Tev1 0.8B (Ollama)", contextWindow: 2048 },
        { id: "nimble:9b", name: "Nimble 9B (Ollama)", contextWindow: 8192 },
      ].map<ClassifierModel<"typesafe-system-one">>((model) => ({
        ...model,
        type: "classifier",
        provider: "ollama",
        api: "typesafe-system-one",
        baseUrl: "http://127.0.0.1:11434/v1",
        input: ["text"],
        cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 },
      })),
    }),
  );
}
