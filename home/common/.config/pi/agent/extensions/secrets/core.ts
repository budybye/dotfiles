import { createHmac } from "node:crypto";

// omp の secrets.enabled に倣う: 秘密値をモデルに見せず、ツール実行時にだけ元の値へ戻す。
// omp にある衝突対策、replace モード、secrets.yml、フレンドリー名のヒント(:L など)は持たない。

const MIN_LEN = 8;
const SECRET_NAME = /(KEY(?!BOARD)|SECRET|TOKEN|PASSWORD|PASS|AUTH(?!OR(?:_|$))|CREDENTIAL|PRIVATE|OAUTH)/i; // GIT_AUTHOR_NAME は秘密でない
const PLACEHOLDER = /\$\$(?:[A-Z0-9]{1,32}_)?([0-9A-F]{12})\$\$/g;

// 検出は「形が決まっている」ものだけ。JSON キーなどからの推測(エントロピー)は誤検出が多いので持たない。
const DETECTORS: [label: string, re: RegExp][] = [
	["PRIVATEKEY", /-----BEGIN (?:[A-Z0-9 ]+ )?PRIVATE KEY-----[\s\S]*?-----END (?:[A-Z0-9 ]+ )?PRIVATE KEY-----/g],
	["AWSKEY", /\b(?:AKIA|ASIA)[A-Z0-9]{16}\b/g],
	["GITHUBTOKEN", /\b(?:gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{40,})/g],
	["GITLABTOKEN", /\bglpat-[A-Za-z0-9_-]{20,}/g],
	["APIKEY", /\bsk-[A-Za-z0-9_-]{20,}/g], // OpenAI と Anthropic (sk-ant-...)
	["GOOGLEAPIKEY", /\bAIza[0-9A-Za-z_-]{35}\b/g],
	["SLACKTOKEN", /\bxox[baprs]-[A-Za-z0-9-]{10,}/g],
	["NPMTOKEN", /\bnpm_[A-Za-z0-9]{36}\b/g],
	["STRIPEKEY", /\b(?:[sr]k_(?:live|test)_|whsec_)[A-Za-z0-9]{20,}/g],
	["HFTOKEN", /\bhf_[A-Za-z0-9]{30,}/g],
	["SENDGRIDKEY", /\bSG\.[A-Za-z0-9_-]{16,}\.[A-Za-z0-9_-]{16,}/g],
	["JWT", /\beyJ[A-Za-z0-9_-]+\.eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]{8,}/g],
	["BEARER", /(?<=\bBearer\s+)[A-Za-z0-9._~+/=-]{20,}/g],
	// 伏せた後のプレースホルダもパスワードの形に合うので、もう一度伏せないよう除く
	["DBPASSWORD", /(?<=\b[a-z][a-z0-9+.-]*:\/\/[^\s:@/]+:)(?!\$\$(?:[A-Z0-9]{1,32}_)?[0-9A-F]{12}\$\$@)[^\s@/]{8,}(?=@)/gi],
];

export type EnvSecret = { name: string; value: string };

/** 名前が秘密らしく、値が 8 文字以上の環境変数。パス(SSH_AUTH_SOCK など)は置換しても得がないので除く。 */
export function collectEnvSecrets(env: Record<string, string | undefined>): EnvSecret[] {
	const found: EnvSecret[] = [];
	for (const [name, value] of Object.entries(env)) {
		if (!value || value.length < MIN_LEN || !SECRET_NAME.test(name)) continue;
		if (value.startsWith("/") || value.startsWith("~")) continue;
		found.push({ name, value });
	}
	return found.sort((a, b) => b.value.length - a.value.length);
}

export class Shroud {
	readonly #key: string;
	readonly #env: EnvSecret[];
	readonly #byHash = new Map<string, string>();

	constructor(key: string, env: Record<string, string | undefined>) {
		this.#key = key;
		this.#env = collectEnvSecrets(env);
		// 環境変数の秘密は、まだモデルに出ていなくても戻せるようにしておく。
		for (const { name, value } of this.#env) this.#placeholder(value, name);
	}

	#placeholder(value: string, label: string): string {
		const hash = createHmac("sha256", this.#key).update(value).digest("hex").slice(0, 12).toUpperCase();
		this.#byHash.set(hash, value);
		const name = label.toUpperCase().replace(/[^A-Z0-9]/g, "").slice(0, 32);
		return name ? `$$${name}_${hash}$$` : `$$${hash}$$`;
	}

	obfuscateText(text: string): string {
		if (text.length < MIN_LEN) return text;
		for (const { name, value } of this.#env) {
			if (text.includes(value)) text = text.replaceAll(value, () => this.#placeholder(value, name));
		}
		for (const [label, re] of DETECTORS) {
			text = text.replace(re, (match) => this.#placeholder(match, label));
		}
		return text;
	}

	restoreText(text: string): string {
		if (!text.includes("$$")) return text;
		return text.replace(PLACEHOLDER, (match, hash: string) => {
			const value = this.#byHash.get(hash);
			// 秘密の一部が別の秘密だと、値の中にもプレースホルダが入っている
			return value === undefined ? match : this.restoreText(value);
		});
	}

	/** 文字列だけを置換した写しを返す。変化がなければ同じ参照を返す。素の配列とオブジェクト以外は触らない。 */
	obfuscateValue<T>(value: T): T {
		return this.#map(value, (s) => this.obfuscateText(s));
	}

	/** ツール引数の文字列を、元の値へ in-place で戻す。 */
	restoreInPlace(value: unknown): void {
		if (Array.isArray(value)) {
			value.forEach((item, i) => {
				if (typeof item === "string") value[i] = this.restoreText(item);
				else this.restoreInPlace(item);
			});
		} else if (isPlainObject(value)) {
			for (const [key, item] of Object.entries(value)) {
				if (typeof item === "string") value[key] = this.restoreText(item);
				else this.restoreInPlace(item);
			}
		}
	}

	#map<T>(value: T, fn: (s: string) => string): T {
		if (typeof value === "string") return fn(value) as T;
		if (Array.isArray(value)) {
			const mapped = value.map((item) => this.#map(item, fn));
			return mapped.some((item, i) => item !== value[i]) ? (mapped as T) : value;
		}
		if (!isPlainObject(value)) return value;
		let changed = false;
		const out: Record<string, unknown> = {};
		for (const [key, item] of Object.entries(value)) {
			const mapped = this.#map(item, fn);
			if (mapped !== item) changed = true;
			out[key] = mapped;
		}
		return changed ? (out as T) : value;
	}
}

function isPlainObject(value: unknown): value is Record<string, unknown> {
	if (value === null || typeof value !== "object") return false;
	const proto = Object.getPrototypeOf(value);
	return proto === Object.prototype || proto === null;
}
