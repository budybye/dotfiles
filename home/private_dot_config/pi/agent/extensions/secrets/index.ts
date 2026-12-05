import { randomBytes } from "node:crypto";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { dirname, join } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { Shroud } from "./core.js";

// 同じ値が毎回同じプレースホルダになるよう、鍵を保存する(プロンプトキャッシュを保つため)。
// 読み書きに失敗したら、この起動限りの鍵で続ける。
function loadKey(): string {
	const path = join(process.env.PI_CODING_AGENT_DIR ?? join(homedir(), ".config", "pi", "agent"), "secret-placeholder.key");
	try {
		return readFileSync(path, "utf8").trim();
	} catch {
		const key = randomBytes(32).toString("hex");
		try {
			mkdirSync(dirname(path), { recursive: true });
			writeFileSync(path, key, { mode: 0o600 });
		} catch {}
		return key;
	}
}

export default function secrets(pi: ExtensionAPI): void {
	const shroud = new Shroud(loadKey(), process.env);

	// モデルに送る前に伏せる。セッションには元の値が残り、画面にもそのまま出る。
	pi.on("before_provider_request", (event) => {
		const payload = shroud.obfuscateValue(event.payload);
		return payload === event.payload ? undefined : payload;
	});

	// モデルが書いたプレースホルダを、実行の直前に元の値へ戻す。
	pi.on("tool_call", (event) => {
		shroud.restoreInPlace(event.input);
	});
}
