#!/usr/bin/env node

/**
 * Compact one saved Codex thread through the Codex app server.
 * Codex exec has no compact command, so this drives `codex app-server` over JSON-RPC on stdio:
 * initialize, resume the thread, start a compaction, and wait until the compaction item completes.
 * Prints newline-delimited JSON events, ending with `{"type":"compacted","thread_id":...}` and a final `agent_message` so the runner sees a reply.
 * Exits nonzero when compaction fails or the server closes first.
 *
 * @example
 * node compact-codex.mjs --thread 01a2a8bb-2af5-7c11-b610-6265ec22c12f --cwd /repo
 */
import { spawn } from "node:child_process";
import { createInterface } from "node:readline";

const args = parseArgs(process.argv.slice(2));
if (!args.thread) {
	console.error("Usage: compact-codex.mjs --thread <threadId> [--cwd <dir>]");
	process.exit(2);
}

// Start the app server
const server = spawn("codex", ["app-server"], {
	cwd: args.cwd ?? process.cwd(),
	stdio: ["pipe", "pipe", "inherit"],
});
const pending = new Map();
let nextId = 1;
let compacted = false;

server.on("exit", (code) => {
	if (compacted) process.exit(0);
	console.error(
		`codex app-server exited with code ${code} before compaction finished`,
	);
	process.exit(1);
});

// Route responses to their requests and watch notifications for the compaction item
createInterface({ input: server.stdout }).on("line", (line) => {
	let message;
	try {
		message = JSON.parse(line);
	} catch {
		return;
	}
	if (message.id !== undefined && pending.has(message.id)) {
		const { resolve, reject } = pending.get(message.id);
		pending.delete(message.id);
		if (message.error) reject(new Error(JSON.stringify(message.error)));
		else resolve(message.result);
		return;
	}
	if (isCompactionDone(message)) finish();
});

// Run the handshake, resume, and compaction
try {
	await request("initialize", {
		clientInfo: { name: "eval-agents-md", version: "1.0.0" },
	});
	notify("initialized");
	await request("thread/resume", { threadId: args.thread });
	await request("thread/compact/start", { threadId: args.thread });
} catch (error) {
	console.error(`compaction failed: ${error.message}`);
	server.kill();
	process.exit(1);
}

/**
 * Send one JSON-RPC request and resolve with its result.
 *
 * @example
 * await request("thread/resume", { threadId });
 */
function request(method, params) {
	const id = nextId++;
	server.stdin.write(
		`${JSON.stringify({ jsonrpc: "2.0", id, method, params })}\n`,
	);
	return new Promise((resolve, reject) => pending.set(id, { resolve, reject }));
}

/**
 * Send one JSON-RPC notification.
 *
 * @example
 * notify("initialized");
 */
function notify(method) {
	server.stdin.write(`${JSON.stringify({ jsonrpc: "2.0", method })}\n`);
}

/**
 * Report whether a server notification marks the compaction as finished.
 *
 * @example
 * isCompactionDone({ method: "thread/compacted", params: { threadId } }); // true
 */
function isCompactionDone(message) {
	if (message.method === "thread/compacted") return true;
	return (
		message.method === "item/completed" &&
		message.params?.item?.type === "contextCompaction"
	);
}

/**
 * Print the result events and stop the server.
 *
 * @example
 * finish();
 */
function finish() {
	if (compacted) return;
	compacted = true;
	console.log(JSON.stringify({ type: "compacted", thread_id: args.thread }));
	console.log(JSON.stringify({ type: "agent_message", text: "Compacted." }));
	server.kill();
}

/**
 * Parse `--name value` pairs.
 *
 * @example
 * parseArgs(["--thread", "abc"]); // { thread: "abc" }
 */
function parseArgs(argv) {
	const parsed = {};
	for (let index = 0; index < argv.length; index += 2)
		parsed[argv[index].slice(2)] = argv[index + 1];
	return parsed;
}
