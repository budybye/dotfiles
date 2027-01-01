import { describe, expect, test } from "bun:test";
import { Shroud, collectEnvSecrets } from "./core.ts";

// トークン風の文字列は連結で作る。リポジトリの gitleaks にソースとして検出されないようにするため。
const ghp = `ghp_${"a1B2".repeat(10)}`;
const anthropic = `sk-ant-${"x9Y8".repeat(8)}`;
const env = { MY_API_TOKEN: "env-secret-value-1234", SHORT_PASSWORD: "short", SSH_AUTH_SOCK: "/private/tmp/agent.sock", HOME: "/Users/x" };
const make = (key = "k1") => new Shroud(key, env);

describe("環境変数の秘密", () => {
	test("伏せて、元に戻せる", () => {
		const s = make();
		const hidden = s.obfuscateText("token=env-secret-value-1234 done");
		expect(hidden).not.toContain("env-secret-value-1234");
		expect(hidden).toMatch(/\$\$MYAPITOKEN_[0-9A-F]{12}\$\$/);
		expect(s.restoreText(hidden)).toBe("token=env-secret-value-1234 done");
	});

	test("8 文字未満の値とパスは対象にしない", () => {
		expect(collectEnvSecrets(env).map((e) => e.name)).toEqual(["MY_API_TOKEN"]);
		expect(collectEnvSecrets({ GIT_AUTHOR_NAME: "budybye-long", HTTP_AUTHORIZATION: "long-enough-1", OPENAI_APIKEY: "long-enough-2" }).length).toBe(2);
		expect(make().obfuscateText("short /private/tmp/agent.sock")).toBe("short /private/tmp/agent.sock");
	});
});

describe("形で検出する秘密", () => {
	const cases: [string, string][] = [
		["GitHub", `export T=${ghp}`],
		["Anthropic", `key ${anthropic} end`],
		["Bearer", `Authorization: Bearer ${"Zx9fQ2LmN8vB4tR7yU1pW3sD".repeat(1)}`],
		["DB URL のパスワード", `postgres://user:${"Zx9fQ2LmN8vB4tR7"}@host/db`],
	];
	for (const [name, text] of cases) {
		test(`${name}: 伏せて、元に戻せる`, () => {
			const s = make();
			const hidden = s.obfuscateText(text);
			expect(hidden).not.toBe(text);
			expect(s.restoreText(hidden)).toBe(text);
		});

		test(`${name}: 2 回かけても同じ`, () => {
			const s = make();
			const once = s.obfuscateText(text);
			expect(s.obfuscateText(once)).toBe(once);
		});
	}

	test("DB のパスワードが環境変数の秘密と重なっても、元に戻せる", () => {
		for (const password of ["env-secret-value-1234", "pre-env-secret-value-1234"]) {
			const s = make();
			const text = `postgres://user:${password}@host/db`;
			const hidden = s.obfuscateText(text);
			expect(hidden).not.toContain("env-secret-value-1234");
			expect(s.restoreText(hidden)).toBe(text);
		}
	});

	test("DB URL はパスワードだけを伏せる", () => {
		expect(make().obfuscateText("postgres://user:Zx9fQ2LmN8vB4tR7@host/db")).toMatch(/^postgres:\/\/user:\$\$DBPASSWORD_[0-9A-F]{12}\$\$@host\/db$/);
	});
});

describe("性質", () => {
	test("2 回かけても同じ(冪等)", () => {
		const s = make();
		const once = s.obfuscateText(`a ${ghp} b env-secret-value-1234`);
		expect(s.obfuscateText(once)).toBe(once);
	});

	test("同じ鍵なら同じプレースホルダ、鍵が違えば別物", () => {
		const text = `x ${ghp}`;
		expect(make("k1").obfuscateText(text)).toBe(make("k1").obfuscateText(text));
		expect(make("k1").obfuscateText(text)).not.toBe(make("k2").obfuscateText(text));
	});

	test("知らないプレースホルダは触らない", () => {
		expect(make().restoreText("$$FOO_0123456789AB$$")).toBe("$$FOO_0123456789AB$$");
	});
});

describe("構造", () => {
	test("文字列だけを置換し、変化がなければ同じ参照を返す", () => {
		const s = make();
		const clean = { a: [1, true, null, "plain"], b: { c: 2 } };
		expect(s.obfuscateValue(clean)).toBe(clean);
		const out = s.obfuscateValue({ n: 1, list: [{ text: `k ${ghp}` }], date: new Date(0) });
		expect(out.list[0].text).not.toContain(ghp);
		expect(out.n).toBe(1);
		expect(out.date).toBeInstanceOf(Date);
	});

	test("ツール引数を in-place で戻す", () => {
		const s = make();
		const input = { command: `curl -H "Authorization: Bearer ${s.obfuscateText(ghp)}"`, nested: { args: [s.obfuscateText(ghp)] } };
		s.restoreInPlace(input);
		expect(input.command).toContain(ghp);
		expect(input.nested.args[0]).toBe(ghp);
	});
});
