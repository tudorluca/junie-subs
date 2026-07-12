# Four-Way Comparison: alex vs. dario vs. meridian vs. CLIProxyAPI

**Source repositories:** [meridian](https://github.com/rynfar/meridian) · [CLIProxyAPI](https://github.com/router-for-me/CLIProxyAPI) · [alex](https://github.com/madhavajay/alex) · [dario](https://github.com/askalf/dario)

## TL;DR
- **CLIProxyAPI exists, is real, and is by far the largest of the four**: a Go proxy (router-for-me org, originally luispater) with ~40k stars (the live GitHub header read 40.1k–40.5k on Jul 12, 2026), 6.6k forks, 2,909 commits, 732+ releases, latest **v7.2.69 (Jul 12, 2026, 13:38 UTC, signed by luispater/Luis Pater)**, MIT-licensed. It is a broad multi-provider CLI-subscription gateway centered on Google (Gemini CLI/Antigravity/AI Studio/Vertex) and OpenAI Codex, with Claude, Grok, Qwen, iFlow, Kimi as additional providers.
- **The hypothesis is CONFIRMED with a caveat**: CLIProxyAPI is a broader, more mature, more Google/Gemini-and-Codex-centric superset of `alex`'s core proxy function — but unlike the "no fingerprint spoofing" framing, its Claude support DOES include an opt-in fingerprint/cloak layer (Claude Code system-prompt injection, zero-width sensitive-word obfuscation, cached user_id, experimental cch request signing), putting its Claude path philosophically closer to `dario` than to `meridian`.
- **These four are not equivalent competitors**: CLIProxyAPI and alex are multi-provider gateways (CLIProxyAPI a near-superset of alex); dario and meridian are Claude-only specialists. Pick CLIProxyAPI when Google/Gemini + Codex breadth, scale, and ecosystem matter; pick meridian for the safest Claude-only path; pick dario for maximal Claude-subscription throughput; pick alex for a Mac-native, curated multi-provider experience with a Dario upstream mode.

---

## Key Findings

1. **Verified existence & scale.** `router-for-me/CLIProxyAPI` is public and reachable. Live GitHub pages (Jul 12, 2026) showed **~40.1k–40.5k stars** (the header rendered "Star 40.5k" on the Releases page and "Star 40.1k" on the Issues page the same day), 6.6k forks, 2,909 commits, 732 releases, latest tag **v7.2.69 (Jul 12, 2026)**, 62 open issues, 195 open PRs, MIT license, 100% Go, created 2025-07-01. Two stale figures are worth flagging: the GitHub REST API JSON is serving a cache dated 2026-06-04 (36,061 stars / 401 open issues), and the project's own Mintlify docs still claim "15,500+ developers" — both are well below the live count. The live HTML is authoritative. Org `router-for-me` is a verified org with ~14 repos incl. Cli-Proxy-API-Management-Center (WebUI, TypeScript), EasyCLI (Tauri desktop GUI, archived), CLIProxyAPIPlus (Go, third-party-provider variant), CLIProxyAPIBusiness, and docs repos. Lead maintainer is "luispater" (Luis Pater), signing releases with verified GPG key `5C3130A8F5AD576F`; contributor LTbinglingfeng is also active. Originally hosted at `luispater/CLIProxyAPI`, later moved under the `router-for-me` org.

2. **What it is.** A self-hosted Go daemon that wraps subscription/OAuth-based AI CLIs (Gemini CLI, Antigravity, OpenAI Codex, Claude Code, Grok, Qwen Code, iFlow, Kimi) and re-exposes them as OpenAI-, Gemini-, Claude-, and Codex(Responses)-compatible HTTP endpoints, with multi-account pooling and cross-format translation. Same problem class as the other three (turn a paid subscription into a local API for third-party coding tools), but much wider provider coverage and Google-centric.

3. **Broadest provider matrix of the four.** Upstreams: Gemini CLI (OAuth), Google Antigravity (OAuth), Google AI Studio (Generative Language API keys), Vertex AI (service-account JSON or API key), OpenAI Codex/ChatGPT (OAuth), Claude Code/Claude Max (OAuth), xAI Grok (OAuth), Qwen Code (OAuth device flow), iFlow (OAuth), Kimi, plus arbitrary OpenAI-compatible upstreams (e.g., OpenRouter) via config.

4. **Cross-format translation is a first-class core feature.** Exposes OpenAI Chat Completions (`/v1/chat/completions`), OpenAI Responses, Anthropic Messages (`/v1/messages`), Gemini (`/v1beta/.../generateContent` + `streamGenerateContent`), the Gemini CLI internal API, and Vertex-style endpoints — and translates between all of them (e.g., OpenAI Responses ⇄ Gemini native, OpenAI `reasoning_effort` ⇄ Gemini `thinkingConfig`). This is a superset of alex's four-dialect translation.

5. **Claude support uses an opt-in cloak/fingerprint layer.** Config `cloak` block (mode auto/always/never), `strict-mode` (strip user system messages, keep only Claude Code prompt), `sensitive-words` (zero-width-char obfuscation via Aho-Corasick), `cache-user-id`, and `experimental-cch-signing` (sign `/v1/messages` body with Claude Code's current cch algorithm). Auto mode injects Claude Code's identity/system prompt when the client isn't Claude Code. This is spoofing/stealth behavior, contradicting a "sanctioned auth only" reading.

6. **Bans are real and documented in its own tracker.** Multiple issues/discussions report Google Antigravity/Gemini-CLI 403 bans and Claude-subscription bans after using the proxy. Named examples: Issue #1803 reports a Google account "permanently suspended. The official reason given was 'logging in using third-party software.'" Issues #1823/#1637 show the verbatim 403 payload: "This service has been disabled in this account for violation of Terms of Service… reason: TOS_VIOLATION, domain: cloudcode-pa.googleapis.com." A discussion (#1779) response bluntly advises "use an account that you don't care much about." This is the same countermeasure environment dario/meridian operate in.

---

## Details

### Architecture, runtime, build
- **Language/runtime:** 100% Go; ships as a single static binary (`cli-proxy-api` / `cliproxyapi`), no runtime deps. Also a reusable Go SDK (`github.com/router-for-me/CLIProxyAPI/vN/sdk/cliproxy`) to embed the proxy in other apps, plus a C-ABI dynamic-library plugin system (executors, translators, schedulers, model routers, request/response interceptors).
- **Form factor:** long-running HTTP daemon + CLI auth subcommands (`--login`, `--codex-login`, `--claude-login`, `--qwen-login`, `--iflow-login`, `--antigravity-login`, `--gemini-web-auth`). Not a library-first tool; the daemon is the product.
- **Distribution:** GitHub release binaries (Linux GLIBC-2.17 baseline + musl "no-plugin" builds, FreeBSD arm64, macOS, Windows), Homebrew (`brew install cliproxyapi`), winget (`LuisPater.CLIProxyAPI`), Docker Hub image (`eceasy/cli-proxy-api`), docker-compose (single + cluster), systemd. Cloud-deploy guides for VPS, Render, Railway, HuggingFace, ClawCloud.

### Ports & endpoints
- Default API port **8317**. OAuth callback ports: Gemini 8085, Codex 1455, Claude 54545, iFlow 11451, Antigravity 51121. Management WebUI at `/management.html` on the API port (bundled since v6.0.19).

### Config model
- YAML (`config.yaml`, from `config.example.yaml`), plus `.env` for storage/secrets, plus a REST **Management API** (`/v0/management/*`) that can read/patch config and upload credentials. **Hot reload** via fsnotify (config + auth-dir watched, SHA256-diffed, debounced ~150 ms config / 1 s server) — no restart to add/remove accounts. Credential/config storage backends: local files, PostgreSQL, S3-compatible object storage, Git.

### Auth, pooling, failover
- Per-provider OAuth login flows; credentials stored as JSON in `~/.cli-proxy-api/` with automatic token refresh (per the Fazm Blog write-up, "Claude tokens last about 7 days, Gemini tokens about 1 hour (with auto-refresh)"; refresh check interval ~5 s). Also accepts provider API keys (Gemini/AI Studio, Vertex, Codex, Claude, OpenAI-compatible). Client-facing auth via `api-keys` list (Bearer).
- **Multi-account pooling** with round-robin (default) or fill-first strategy, per-provider; optional session-affinity (sticky routing keyed on Claude/Codex session IDs); automatic failover when a bound auth is unavailable; `quota-exceeded` handling (switch-project, switch-preview-model, antigravity-credits fallback); per-request retry on 403/408/500/502/503/504; per-auth/per-key SOCKS5/HTTP proxy override; model aliasing, prefixes, and exclusion wildcards.

### Observability
- Since v6.10.0 the core no longer ships built-in usage statistics; observability is offloaded to companion projects (CPA Usage Keeper — SQLite + dashboard; CPA-Manager-Plus — request-level cost estimates w/ LiteLLM price sync; multiple third-party dashboards). In-memory usage aggregation is opt-in (`usage-statistics-enabled`), plus a Redis usage queue and `/usage-queue` management endpoint. There is no Prometheus endpoint in-core (unlike meridian).

### MCP
- **No native MCP support.** "MCP" appears nowhere in README, docs, or config. MCP is handled by downstream coding tools (Claude Code, opencode, Cursor); the proxy transparently relays `mcp__*`-prefixed tool definitions embedded in client request payloads to the upstream (confirmed by Issue #885, where `mcp__*` tool names appear in the forwarded request body). The `plugins` system is a Go C-ABI shared-library mechanism, unrelated to MCP.

### Community & maturity
- Most popular of the four by an order of magnitude (~40k stars vs meridian ~1.3k, dario ~286, alex ~14). Extremely high release cadence (732 releases; several per day observed Jul 6–12). Large downstream ecosystem: forks (CLIProxyAPIPlus, kur4ge, HALDRO/CLIProxyAPI-Extended, ProxyPilot, 9Router, OmniRoute) and dozens of GUIs/dashboards/quota-monitors (Quotio, vibeproxy, ProxyPal, EasyCLI, ZeroLimit, etc.). Trilingual docs (English/中文/日本語 READMEs; docs site English/简体中文/Русский). Heavily discussed in Chinese dev communities (Linux.do tutorials, V2EX, Juejin-style blogs). Commercially entangled: README carries many paid "relay service"/account-vendor sponsors.

### Risk / security posture
- **ToS-evading:** Yes for Claude (cloak/fingerprint layer) and effectively for Google (traffic presented as official CLI clients; documented bans). Not "sanctioned auth only."
- **Binds 0.0.0.0 by default:** `host: ""` binds all interfaces (IPv4+IPv6). Designed to be deployable beyond localhost (explicit VPS/cloud/cluster guides).
- **Management API:** requires a `secret-key` (bcrypt-hashed on startup); localhost-only unless `allow-remote: true`; returns 404 when unset; per-IP lockout after failed attempts (DeepWiki cites `internal/api/handlers/management/handler.go:61`, "tracks failed attempts by client IP"; docs describe ~5 failures → ~30-min ban). A real auth-bypass/lockout regression existed: **Issue #1691** (opened by WhiteBite, Feb 23, 2026), "Management API: secret-key validation always fails with 'invalid management key' (bcrypt verification broken)," affecting v6.8.26-0-plus. The legacy Gemini `CODE_ASSIST_ENDPOINT` load-balancing path is hardcoded to 127.0.0.1 because it has no request auth.
- **Credential blast radius:** stores long-lived OAuth refresh tokens for many providers in one place; a compromised host or exposed management endpoint leaks all of them. Google bans can cascade to the whole Google account.

---

## Comparison

### Feature matrix

| Dimension | alex | dario | meridian | CLIProxyAPI |
|---|---|---|---|---|
| Language/runtime | Rust + Swift | Node/TypeScript | TypeScript/Bun | Go |
| Stars (approx) | ~14 | ~286 | ~1.3k | ~40k |
| License | MIT/Apache-2.0 | MIT | MIT (no LICENSE file) | MIT |
| Default port | 4100 | 3456 | 3456 | 8317 |
| Primary target | Multi-provider | Claude only | Claude only | Multi-provider (Google/Codex-centric) |
| Upstreams | Claude, ChatGPT/Codex, Grok, Gemini | Claude (Pro/Max) | Claude (via official Agent SDK) | Gemini CLI, Antigravity, AI Studio, Vertex, Codex, Claude, Grok, Qwen, iFlow, Kimi, OpenAI-compat |
| Client dialects exposed | Anthropic Messages, OpenAI Chat, OpenAI Responses, Gemini | Anthropic Messages | Anthropic + OpenAI-compatible | OpenAI Chat, OpenAI Responses, Anthropic Messages, Gemini, Vertex |
| Cross-format translation | Yes (4 dialects) | Minimal (wire-shape replay) | Yes | Yes (broadest) |
| Multi-account pooling | Credential vault | Yes (headroom-routing) | Multi-profile | Yes (round-robin/fill-first, session-affinity, failover) |
| Fingerprint/stealth | No | Yes (core: wire-shape replay to hit five_hour bucket) | No (official Agent SDK) | Yes for Claude (opt-in cloak); presents as official CLIs for Google |
| Observability | SQLite trace store, cost analytics, menu-bar | — | Prometheus, web UI | Opt-in usage; external dashboards; Redis queue; no in-core Prometheus |
| Config/mgmt | macOS app | — | Web UI, multi-profile | YAML + REST Management API + WebUI + hot reload |
| Deployment | macOS-centric | local | local/Bun | binary/Docker/K8s/VPS/cluster/cloud |
| MCP | — | — | — | No (pass-through only) |
| Maturity stage | Early (v0.1.23) | v5.x | v1.45.0 (mature) | Very mature, hyperactive (v7.2.69) |

### Overlap and differentiation
- **vs. alex:** Largest overlap. Both are multi-provider gateways translating across Anthropic/OpenAI-Chat/OpenAI-Responses/Gemini dialects with credential storage and cost/usage visibility. CLIProxyAPI is effectively a **superset of alex's proxy engine**: more upstreams (Qwen, iFlow, Antigravity, Vertex, Grok, Kimi), more deployment targets, hot reload, REST management, clustering, plugin SDK. **alex does things CLIProxyAPI does not**: native macOS menu-bar app, integrated SQLite trace store + cost analytics in-core, curated single-binary desktop UX, and its "Dario mode" (supervising dario as an Anthropic upstream). CLIProxyAPI's equivalents (GUIs, dashboards) are mostly third-party. alex is a polished narrow-audience desktop product; CLIProxyAPI is sprawling infrastructure.
- **vs. dario:** Both will spoof to keep Claude-subscription traffic accepted, but dario is a Claude specialist whose entire design (exact wire-shape replay, max_tokens 64000, effort medium, field ordering, five_hour-bucket targeting, headroom routing) is optimized for maximizing Claude subscription throughput without overage. CLIProxyAPI's Claude cloak is one opt-in module among a dozen providers; it is broader but shallower on Claude-specific billing-bucket tuning. If Claude throughput/economics is the only goal, dario is more specialized.
- **vs. meridian:** Categorically different philosophy. meridian bridges Anthropic's **official Claude Agent SDK `query()`** with no token extraction or fingerprint spoofing — the sanctioned path. CLIProxyAPI extracts/stores OAuth tokens and (for Claude) offers cloak/fingerprinting. meridian is the conservative, ToS-respecting Claude-only tool with Prometheus + session/subagent budgeting; CLIProxyAPI is the maximalist, higher-risk, everything-provider tool.

### Is its Claude support first-class or an afterthought?
First-class in **breadth** (OAuth login, Messages endpoint, multi-account pooling, cloak, cch-signing, model aliasing/fallback) but **not** the project's center of gravity — Google (Gemini CLI/Antigravity/AI Studio/Vertex) and OpenAI Codex are the marquee use cases, reflected in the repo description, topics, and ban-report volume. Its Claude stealth is less specialized than dario's and less safe than meridian's.

### Are the four competitors, complements, or different categories?
Two categories: **multi-provider gateways** (CLIProxyAPI, alex) and **Claude specialists** (dario, meridian). Within category they compete; across categories they can complement (e.g., alex's "Dario mode" literally uses dario as an upstream; one could equally front CLIProxyAPI or meridian behind alex). CLIProxyAPI is the category-defining heavyweight for multi-provider/Google-centric use; the other three occupy narrower, more opinionated niches.

---

## Recommendations

**Use CLIProxyAPI when:**
- You want one endpoint spanning **Google (Gemini CLI/Antigravity/AI Studio/Vertex) + OpenAI Codex + Claude + Grok/Qwen/iFlow/Kimi**, especially if Google models are central.
- You need **server/VPS/cluster deployment**, hot-reload, a REST management API, multi-account pooling with failover, and clustering — i.e., team-gateway infrastructure, not a desktop app.
- You want the largest ecosystem/community and fastest feature velocity, and can tolerate churn.

**Prefer an alternative when:**
- **meridian** — you want Claude only via the **officially sanctioned** Agent SDK path (lowest ban risk), with Prometheus/web UI and session budgeting.
- **dario** — you want to **maximize Claude subscription throughput/economics** (five_hour-bucket targeting, headroom routing) and accept cat-and-mouse risk.
- **alex** — you want a **Mac-native, curated multi-provider** experience with in-app trace/cost analytics and the option to supervise dario as an upstream, and you don't need server-scale deployment.

**Staged adoption for CLIProxyAPI:**
1. **Pilot (throwaway accounts).** Run locally, bind `host: "127.0.0.1"`, set a strong `secret-key`, keep `allow-remote: false`. Use burner Google/OpenAI/Claude accounts — bans (Issues #1803, #1823, #1637) are documented and can cascade to your whole Google account.
2. **Harden.** Never expose 8317 or `/management.html` to the public internet; put remote access behind VPN/Tailscale/authenticated reverse proxy. Pin a known-good release (avoid regressions like #1691). Add per-account outbound proxies if pooling.
3. **Scale.** Move to Docker/systemd with a persisted `auth/` dir, PostgreSQL/S3/Git credential storage, and an external usage dashboard (CPA Usage Keeper / CPA-Manager-Plus).

**Thresholds that change the recommendation:**
- If your primary account is a high-value Google Workspace/personal Google account you can't risk → do **not** run the Gemini/Antigravity paths; prefer meridian (Claude) or isolate on burner accounts.
- If you only need Claude → drop CLIProxyAPI for meridian (safety) or dario (throughput).
- If you need Prometheus-native metrics in-core → meridian; CLIProxyAPI needs external tooling.
- If you're macOS desktop-only and want zero server ops → alex.

---

## Caveats
- **Stars/metadata discrepancy:** three different counts were live simultaneously on Jul 12, 2026 — GitHub HTML header ~40.1k–40.5k (authoritative), GitHub REST API cache 36,061 (dated 2026-06-04), and the project's own Mintlify docs "15,500+" (badly stale). All live figures are point-in-time and moving fast.
- **Fast-moving target:** 732 releases and multiple-per-day cadence mean specific config keys/features may shift; version-pin and re-verify.
- **ToS/legal:** Using CLIProxyAPI to route subscription traffic into third-party tools violates provider ToS (Google, Anthropic, OpenAI); bans are documented in its own tracker. Fingerprint cloaking for Claude is explicitly stealth.
- **Commercial entanglement:** README is heavily monetized with paid relay-service and account-vendor sponsorships; treat the project's self-framing accordingly.
- **Unverified/undocumented:** In-core Prometheus is absent (confirmed by omission, not a stated non-feature). The three prior tools' facts (alex, dario, meridian) are carried over from the existing verified comparison and were not re-verified in this pass.