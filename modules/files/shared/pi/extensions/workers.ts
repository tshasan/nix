/**
 * /workers: pick the model subagents run on, without leaving the session.
 *
 * Rewrites the `model:` line in the frontmatter of ~/.pi/agent/agents/*.md.
 * The subagent extension re-reads those files on every call, so the change
 * applies to the next delegation. "Follow main model" removes the line, so
 * subagents inherit whatever /model or Ctrl+P last picked, thinking included.
 *
 *   /workers           set every agent
 *   /workers scout     set one agent
 *
 * At startup, a pin to a model this machine has no credentials for is removed
 * so its subagents fall back to the main model instead of failing.
 */

import * as fs from "node:fs";
import * as path from "node:path";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";
import { getAgentDir } from "@earendil-works/pi-coding-agent";

const FOLLOW = "Follow main model";
const FENCE = "---";
const MODEL_KEY = "model:";

interface Agent {
	name: string;
	file: string;
	head: string[];
	body: string[];
}

function agentsDir(): string {
	return path.join(getAgentDir(), "agents");
}

function readAgent(file: string): Agent | undefined {
	const lines = fs.readFileSync(file, "utf-8").split("\n");
	const close = lines.indexOf(FENCE, 1);
	if (lines[0] !== FENCE || close === -1) return undefined;
	return {
		name: path.basename(file, ".md"),
		file,
		head: lines.slice(1, close),
		body: lines.slice(close + 1),
	};
}

function loadAgents(): Agent[] {
	const dir = agentsDir();
	if (!fs.existsSync(dir)) return [];
	return fs
		.readdirSync(dir)
		.filter((f) => f.endsWith(".md"))
		.map((f) => readAgent(path.join(dir, f)))
		.filter((a): a is Agent => a !== undefined);
}

function pinnedModel(agent: Agent): string | undefined {
	const line = agent.head.find((l) => l.startsWith(MODEL_KEY));
	return line?.slice(MODEL_KEY.length).trim() || undefined;
}

function writeModel(agent: Agent, model: string | undefined): void {
	const head = agent.head.filter((l) => !l.startsWith(MODEL_KEY));
	if (model) {
		const at = head.findIndex((l) => l.startsWith("description:"));
		head.splice(at === -1 ? head.length : at + 1, 0, `${MODEL_KEY} ${model}`);
	}
	fs.writeFileSync(agent.file, [FENCE, ...head, FENCE, ...agent.body].join("\n"), "utf-8");
}

function availableModels(ctx: ExtensionContext): string[] {
	return ctx.modelRegistry.getAvailable().map((m) => `${m.provider}/${m.id}`);
}

function modelChoices(ctx: ExtensionContext): string[] {
	const scoped = ctx.scopedModels.map((s) => `${s.model.provider}/${s.model.id}`);
	return [...new Set(scoped.length > 0 ? scoped : availableModels(ctx))];
}

export default function (pi: ExtensionAPI) {
	pi.on("session_start", async (_event, ctx) => {
		const available = new Set(availableModels(ctx));
		const unpinned: string[] = [];
		for (const agent of loadAgents()) {
			const model = pinnedModel(agent);
			if (model && !available.has(model)) {
				writeModel(agent, undefined);
				unpinned.push(`${agent.name} (${model})`);
			}
		}
		if (unpinned.length > 0) {
			ctx.ui.notify(
				`No credentials for ${unpinned.join(", ")}; these subagents now follow the main model. Use /workers to pick another.`,
				"warning",
			);
		}
	});

	pi.registerCommand("workers", {
		description: "Pick the model subagents run on (all agents, or /workers <agent>)",
		getArgumentCompletions: (prefix) => {
			const items = loadAgents()
				.filter((a) => a.name.startsWith(prefix))
				.map((a) => ({ value: a.name, label: a.name }));
			return items.length > 0 ? items : null;
		},
		handler: async (args, ctx) => {
			const wanted = args.trim();
			const agents = loadAgents().filter((a) => !wanted || a.name === wanted);
			if (agents.length === 0) {
				ctx.ui.notify(wanted ? `No agent named ${wanted}` : `No agents in ${agentsDir()}`, "error");
				return;
			}

			const summary = agents.map((a) => `${a.name}: ${pinnedModel(a) ?? "main"}`).join(", ");
			const choice = await ctx.ui.select(`Subagent model (${summary})`, [FOLLOW, ...modelChoices(ctx)]);
			if (!choice) return;

			const model = choice === FOLLOW ? undefined : choice;
			for (const agent of agents) writeModel(agent, model);
			ctx.ui.notify(`${wanted || "All agents"} → ${model ?? "main model"}`, "info");
		},
	});
}
