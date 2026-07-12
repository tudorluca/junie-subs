# Alex vs Dario vs Meridian vs CLIProxyAPI

**Research date:** 12 July 2026  
**Scope:** Architecture, provider and protocol coverage, authentication, routing, observability, extensibility, operational maturity, security posture, failure modes, and practical selection guidance.

**Source repositories:** [meridian](https://github.com/rynfar/meridian) · [CLIProxyAPI](https://github.com/router-for-me/CLIProxyAPI) · [alex](https://github.com/madhavajay/alex) · [dario](https://github.com/askalf/dario)

## Executive conclusion

These projects overlap at the HTTP boundary, but they are not interchangeable.

- **Alex** is an instrumented local research gateway. Its strongest feature is not routing; it is the ability to capture, inspect, search, tag, and analyze complete LLM traffic across several providers.
- **Dario** is a specialized Claude-subscription router. Its strongest features are Claude Code request fidelity, multi-account pool management, quota-aware routing, sticky sessions, and failover.
- **Meridian** is a Claude-first interoperability bridge built around Anthropic’s official Agent SDK. Its strongest features are architectural cleanliness, session handling, operational metrics, and a straightforward request-plugin model.
- **CLIProxyAPI** is a broad multi-provider gateway framework. It has the largest protocol/provider surface, the deepest extensibility model, the largest ecosystem, and the strongest case for becoming shared infrastructure rather than a personal utility.

### My recommendation

For a **shared internal gateway used by several developers and tools**, choose **CLIProxyAPI**, but deploy it as real infrastructure: restrict the bind address, require client authentication, terminate TLS, pin versions, stage upgrades, and keep plugins disabled unless reviewed.

For a **Claude-only subscription pool**, choose **Dario**. Its specialization is an advantage, not a limitation.

For the **cleanest Claude-first bridge**, especially where using the official Anthropic SDK matters more than provider breadth, choose **Meridian**.

For **research, debugging, prompt/agent forensics, and comparative experiments**, choose **Alex**.

None of these should be treated as a vendor-supported replacement for official provider APIs in regulated or SLA-bound production.

---

## The fundamental distinction

All four expose familiar LLM API shapes, but their centers of gravity differ:

| Project | What it really is |
|---|---|
| **Alex** | An observability-first, multi-provider local LLM gateway |
| **Dario** | A Claude subscription-preserving router and account pool |
| **Meridian** | An Anthropic Agent SDK-to-standard-API bridge |
| **CLIProxyAPI** | A multi-provider protocol router, credential pool, and embeddable gateway framework |

This distinction matters more than their overlapping support for `/v1/messages`, `/v1/chat/completions`, streaming, tools, and OAuth.

---

## High-level comparison

| Dimension | Alex | Dario | Meridian | CLIProxyAPI |
|---|---|---|---|---|
| **Primary focus** | Traceable multi-provider experiments | Claude subscription routing | Official-SDK Claude interoperability | General multi-provider gateway infrastructure |
| **Provider breadth** | Claude, Codex/OpenAI, Gemini, Grok | Claude plus configurable OpenAI-compatible/local backends | Claude | Codex/OpenAI, Claude, Gemini, Grok, Vertex, Kimi, AI Studio/Antigravity, OpenAI-compatible upstreams, plugins |
| **Inbound protocols** | Anthropic Messages, OpenAI Chat, OpenAI Responses, Gemini generateContent | Anthropic Messages, OpenAI Chat | Anthropic Messages, OpenAI-compatible endpoints | OpenAI Chat/Responses, Anthropic, Gemini and provider-specific paths; WebSocket where supported |
| **Subscription/OAuth accounts** | Yes | Yes, Claude-centric | Yes, through Claude/Agent SDK path | Yes, multi-provider |
| **API-key upstreams** | Limited compared with CLIProxyAPI | OpenAI-compatible backends | Not its focus | First-class, per-provider and per-key configuration |
| **Multi-account routing** | Basic provider routing | Strong Claude pool with headroom and failover | Multiple profiles, not a general quota pool | Round-robin or fill-first, retries, cooldowns, account switching, session affinity |
| **Session affinity** | Session tagging and tracing | Sticky account bindings | Persistent Claude sessions | Universal session-to-credential affinity with failover |
| **Observability** | Best built-in forensic tracing | Operational TUI and pool analytics | Telemetry and Prometheus | Core usage stats are limited/externalized; external management and analytics tools available |
| **Extensibility** | APIs, tags, harnesses | Backends, MCP, compatibility layers | Request plugins | Deep provider/auth/router/translator/executor/interceptor plugin APIs plus Go SDK |
| **Deployment posture** | Primarily personal/local | Local, Docker, headless, pool service | Local or containerized Claude bridge | Local, Docker, cluster-oriented deployments, embedded Go service |
| **Implementation** | Rust workspace; macOS UI | JavaScript/TypeScript ecosystem | TypeScript/Bun ecosystem | Go |
| **Best use** | Research and debugging | Claude subscription pooling | Clean Claude bridge | Team-wide multi-provider gateway |
| **Main risk** | Sensitive trace retention and early maturity | Moving-target Claude request fidelity and billing behavior | Claude-only dependency and upstream policy changes | Complexity, exposed defaults, rapid churn, and translation regressions |

---

# Project profiles

## 1. Alex

### What it is good at

Alex is the strongest choice when the gateway itself is part of the experiment.

It accepts several API dialects, routes across multiple subscription-backed providers, and persists rich request/response traces. Its sessions, tags, transcript stitching, token/cost/latency views, TUI, and macOS Trace Browser make it useful for:

- comparing model behavior across providers;
- debugging an agent loop;
- reconstructing a failed tool-use sequence;
- measuring token and latency behavior;
- building datasets from real agent runs;
- inspecting what a coding client actually sends.

Alex is closer to an **LLM traffic laboratory** than a generic reverse proxy.

### Strengths

- First-class full-traffic capture and searchable traces.
- Multiple input protocols and multiple subscription providers.
- Session metadata and trace tagging.
- Good local operator UX, including a native macOS surface.
- Rust implementation and relatively modular internal crates.
- Useful test-harness and smoke-test concepts.

### Weaknesses

- Full prompt and response retention is a privacy and security liability unless explicitly controlled.
- Smaller and younger project than CLIProxyAPI, Dario, or Meridian.
- Less sophisticated account-pool and failure-routing machinery than Dario or CLIProxyAPI.
- Configuration documentation appears less complete than the implemented feature set.
- It is not the best choice for a low-maintenance shared gateway.

### Use Alex when

- you need to understand **why** an agent behaved a certain way;
- you are testing client compatibility or protocol translation;
- you need detailed local traces more than fleet-grade routing;
- you want a controlled research environment across Claude, Codex, Gemini, and Grok.

Do not choose it merely because you need “one endpoint for several providers.” CLIProxyAPI is stronger for that generic requirement.

---

## 2. Dario

### What it is good at

Dario is optimized around a specific problem: exposing Claude Pro/Max subscription capacity to tools that speak Anthropic- or OpenAI-compatible APIs while preserving Claude Code-like request behavior.

Its important features are not generic protocol translation. They are:

- multi-account Claude pools;
- per-model quota/headroom awareness;
- sticky routing for cache locality and conversation consistency;
- automatic failover on quota/rate-limit failures;
- request-shape and system-prompt controls;
- headless administration;
- Docker and server-style operation;
- optional routing to OpenAI-compatible or local backends.

This makes Dario the best fit when several developers or agents need to share multiple Claude subscriptions without manually switching accounts.

### Strengths

- Strong Claude-specific request compatibility.
- Mature pool semantics: quota awareness, sticky bindings, and failover.
- Headless provisioning and administration.
- Useful operational controls without Alex-level prompt retention.
- Can route local OpenAI-compatible inference backends.
- Explicit security controls and conservative loopback defaults.
- Narrower scope than CLIProxyAPI, which can make it easier to reason about.

### Weaknesses

- Claude Code’s wire behavior and Anthropic’s billing classification are moving targets.
- Compatibility logic can become a cat-and-mouse exercise.
- Preserving a Claude Code fingerprint can conflict with faithfully forwarding third-party tool schemas.
- It is unofficial infrastructure built on consumer/team subscription behavior, not a vendor SLA.
- Broader multi-provider routing exists, but it is not the project’s strongest or cleanest capability.

### Use Dario when

- Claude is the main provider;
- you have multiple Claude accounts and care about pool utilization;
- you want graceful 429/quota failover;
- you need a small headless service rather than a general gateway platform;
- you want to attach a local OpenAI-compatible backend without adopting a much larger system.

Do not choose Dario for a provider-neutral internal AI gateway unless Claude remains clearly dominant.

---

## 3. Meridian

### What it is good at

Meridian’s core value is architectural: it bridges Anthropic’s official Agent SDK to standard Anthropic and OpenAI-compatible interfaces.

Instead of primarily imitating Claude Code’s network behavior, it relies on the documented SDK path and exposes that capability to third-party clients. It adds:

- persistent and parallel sessions;
- streaming conversion;
- multiple Claude profiles;
- telemetry and Prometheus metrics;
- multimodal handling;
- passthrough modes;
- request-context plugins;
- verified integrations with common coding clients.

Meridian is the most coherent choice when the real requirement is: **“I want third-party tools to use my Claude environment through the official Agent SDK.”**

### Strengths

- Clean official-SDK-first architecture.
- Strong session management.
- Built-in telemetry and Prometheus metrics.
- Well-documented configuration.
- Simple request plugin hooks and several ecosystem scrubber plugins.
- Good fit for Claude-focused coding workflows.

### Weaknesses

- It is fundamentally Claude-only.
- Its OpenAI compatibility is a client-protocol adapter, not provider diversity.
- Session and passthrough behavior can regress when either the SDK or clients change.
- Extra-usage classification and forwarded beta headers have caused real operational problems.
- Localhost access needs explicit authentication hardening if other local processes are not trusted.

### Use Meridian when

- you only care about Claude;
- the official Anthropic SDK path is a major selection criterion;
- you need standard APIs for OpenCode, Cline, Aider, or similar tools;
- you want strong sessions and metrics without building a general routing platform;
- you prefer a smaller, conceptually cleaner bridge over broad provider support.

Do not choose Meridian when provider failover or multi-provider experimentation is part of the requirement.

---

## 4. CLIProxyAPI

### What it is

CLIProxyAPI is the broadest and most infrastructure-like project in this group.

It combines:

- several client-facing API protocols;
- OAuth-backed CLI subscriptions;
- official API keys;
- custom OpenAI-compatible upstreams;
- multi-account credential pools;
- request and response translation;
- retries, cooldowns, fallback, and session affinity;
- model aliases and provider prefixes;
- management APIs;
- hot-reloaded configuration and credentials;
- a reusable Go SDK;
- an unusually deep plugin system.

It is closer to an open-source **LLM gateway runtime** than a one-purpose subscription proxy.

### Provider and protocol coverage

The project documents compatible interfaces for OpenAI, OpenAI Responses, Gemini, Claude, Codex, and Grok. It supports OAuth-backed access for several CLI ecosystems, direct provider API keys, Vertex-compatible providers, and arbitrary OpenAI-compatible upstreams.

Model exposure can be controlled through:

- per-provider prefixes;
- aliases;
- exclusions with wildcards;
- client-visible display names;
- forced response-model remapping;
- repeated aliases that form an internal model pool;
- global and per-auth OAuth aliases.

This is far more configurable than the other three projects.

### Routing and resilience

CLIProxyAPI supports:

- round-robin and fill-first credential selection;
- configurable retries;
- retrying against a limited number of alternate credentials;
- cooldown scheduling after transient or quota failures;
- optional persisted cooldown state;
- project or preview-model switching on quota exhaustion;
- universal session-affinity extraction from several client-specific fields;
- automatic failover if the session-bound credential becomes unavailable;
- per-key or per-account outbound proxies.

This is a general routing system, whereas Dario’s pool behavior is more specifically optimized for Claude subscriptions.

### Extensibility

CLIProxyAPI has the deepest extension surface in the comparison.

Its Go SDK can embed the entire service and customize:

- middleware;
- routes;
- logging;
- credential stores;
- transports;
- lifecycle hooks;
- provider execution;
- streaming execution;
- request and response translators;
- model registration;
- inbound authentication providers.

Its dynamic plugin API goes further, with capabilities for provider execution, login and token refresh, routing, schedulers, translators, normalizers, interceptors, thinking controls, usage observation, CLI flags, and management endpoints.

This is not comparable to Meridian’s lightweight `onRequest` plugin hook. It is a framework-level extension system.

### Operational maturity

CLIProxyAPI has by far the largest visible ecosystem of the four: management centers, desktop wrappers, launchers, dashboards, usage keepers, IDE integrations, and related tools.

It also has a very high release cadence and a large commit history. That indicates active maintenance, but it does not automatically mean stability. Multiple releases in a day and a broad protocol matrix increase the chance of regressions.

The project externalized much of its persistent usage analytics after version 6.10.0. Strong request-level analytics therefore normally require an additional component such as CPA Usage Keeper or CPA-Manager-Plus.

### Security posture

CLIProxyAPI needs deliberate hardening.

The example configuration defaults the main server host to an empty value, which binds all IPv4 and IPv6 interfaces. TLS is disabled by default. Client API keys are configurable, but an operator can easily deploy the service without setting them.

The management API is more conservative:

- it is disabled when no management secret is configured;
- every management request requires the key, including localhost;
- remote management is disabled by default;
- repeated failed authentication attempts trigger a temporary ban;
- a plaintext configured secret is hashed on startup.

Dynamic plugins are explicitly trusted in-process code. They must be treated like installing a native service extension, not like loading a sandboxed script.

### Current failure modes worth taking seriously

Open issues and recently fixed defects illustrate the cost of its breadth:

- Codex WebSocket bridging has been reported to inflate token usage substantially in some conversations.
- Real Codex payloads have triggered HTTP/2 protocol failures and long retry sequences.
- Tool-call translation has dropped calls or schemas under particular malformed or nonstandard input shapes.
- Grok endpoints and permissions can change underneath the proxy.
- Context-window, multimodal, and model-specific behavior continue to evolve.

These are not reasons to reject the project. They are reasons to pin versions, test the exact client/model/protocol matrix you use, and avoid automatic production upgrades.

### Use CLIProxyAPI when

- you want one internal endpoint for many providers and account types;
- several clients use different API dialects;
- you need multi-account routing beyond Claude;
- you want to embed the gateway in a Go service;
- you expect to add custom providers, routing, authentication, or translation logic;
- you want a community ecosystem of management and desktop tools;
- you are prepared to operate and test a real service.

Do not use it as a casually exposed localhost binary with default configuration.

---

# Direct pairwise distinctions

## Alex vs CLIProxyAPI

They have the most apparent overlap: both are multi-provider and multi-protocol.

Choose **Alex** when the key output is **evidence**: traces, transcripts, cost/latency records, tagged sessions, and debugging.

Choose **CLIProxyAPI** when the key output is **service availability**: broad protocol support, many credentials, resilient routing, plugins, and reusable gateway infrastructure.

CLIProxyAPI is more mature and extensible. Alex is more focused and observability-rich.

## Dario vs CLIProxyAPI

Choose **Dario** for a Claude-heavy account pool where preserving Claude Code behavior and managing plan headroom are central.

Choose **CLIProxyAPI** when Claude is only one of several providers or when clients require multiple protocols and custom routing.

Dario is the better specialist. CLIProxyAPI is the better generalist.

## Meridian vs CLIProxyAPI

Choose **Meridian** when the official Anthropic Agent SDK is a deliberate architectural requirement.

Choose **CLIProxyAPI** when provider diversity, account pooling, or gateway extensibility matter more.

Meridian has a cleaner trust and dependency story for Claude. CLIProxyAPI has a much larger capability and failure surface.

## Dario vs Meridian

This is the most important Claude-only decision.

- **Dario:** optimize for pool operations, request fidelity, quota use, and failover.
- **Meridian:** optimize for using the official SDK path, sessions, plugins, and clean interoperability.

For several Claude subscriptions serving many agents, Dario is more operationally appropriate. For one or a few Claude profiles used through third-party clients, Meridian is usually the cleaner choice.

---

# Scenario recommendations

| Scenario | Recommendation | Why |
|---|---|---|
| Personal multi-provider coding setup | **CLIProxyAPI** | Broadest client and provider compatibility |
| Personal Claude-only setup | **Meridian** | Clean official-SDK path and good session support |
| Multiple Claude Max/Pro accounts | **Dario** | Pool-aware selection, stickiness, and failover |
| Team-wide internal LLM endpoint | **CLIProxyAPI** | Best gateway, extension, and ecosystem story |
| Agent debugging and prompt forensics | **Alex** | Richest traces and transcripts |
| Comparative model research | **Alex** | Sessions, tags, costs, latency, and provider breadth |
| Local Ollama/vLLM routing only | **Dario** or a dedicated local gateway | Dario can front OpenAI-compatible local backends; these projects are otherwise subscription-oriented |
| Custom provider implementation | **CLIProxyAPI** | Executor, translator, auth, model registry, plugin, and SDK APIs |
| Regulated production application | **None as the provider contract** | Use official APIs and vendor-supported controls |
| Small Claude integration inside another service | **Meridian** | Narrower and cleaner than a general gateway |
| High-volume mixed-provider automation | **CLIProxyAPI**, carefully operated | Routing breadth and account pools, with mandatory load and regression testing |

---

# Deployment guidance for CLIProxyAPI

A minimum safe deployment should do all of the following:

1. Set `host: 127.0.0.1` for local-only use, or place it behind a firewall/reverse proxy on a private network.
2. Configure nontrivial client `api-keys`.
3. Terminate TLS at the service or an authenticated reverse proxy.
4. Keep `remote-management.allow-remote: false` unless remote administration is unavoidable.
5. Configure a strong management secret, or leave the management API disabled.
6. Keep dynamic plugins globally disabled until each plugin and registry is reviewed.
7. Pin a tested release; do not blindly auto-upgrade a shared gateway.
8. Exercise every real client/provider/model combination in staging, including tools, streaming, images, thinking blocks, long contexts, and WebSockets.
9. Add external request, latency, error, quota, and token-use monitoring.
10. Back up credential/config state securely and keep OAuth material out of normal logs.
11. Run it under a dedicated OS/container identity with minimal filesystem access.
12. Decide explicitly whether prompt/request logging is permitted; never let it happen accidentally.

---

# Final selection rule

Use this sequence:

1. **Is the system Claude-only?**
   - Yes, and official SDK use is the priority: **Meridian**.
   - Yes, and account pooling/quota routing is the priority: **Dario**.

2. **Is detailed traffic inspection the main goal?**
   - Yes: **Alex**.

3. **Do you need a shared, extensible, multi-provider gateway?**
   - Yes: **CLIProxyAPI**.

4. **Is this regulated, customer-facing, or tied to contractual uptime?**
   - Use official provider APIs as the supported data plane. These tools may still be useful for development, controlled internal routing, or experiments, but not as the only contractual dependency.

---

# Source trail

Primary sources inspected:

- [Alex repository](https://github.com/madhavajay/alex)
- [Dario repository](https://github.com/askalf/dario)
- [Meridian repository](https://github.com/rynfar/meridian)
- [CLIProxyAPI repository](https://github.com/router-for-me/CLIProxyAPI)
- CLIProxyAPI `README.md`
- CLIProxyAPI `config.example.yaml`
- CLIProxyAPI SDK guides: `docs/sdk-usage.md`, `docs/sdk-advanced.md`, `docs/sdk-access.md`, and watcher documentation
- CLIProxyAPI Management API documentation
- CLIProxyAPI plugin API source
- CLIProxyAPI releases and open/recent issue reports
- Anthropic Agent SDK documentation for validating Meridian’s architectural framing

## Evidence limitations

No project publishes a controlled, directly comparable latency or throughput benchmark. Performance rankings based only on implementation language would be misleading; request translation, upstream latency, token refresh, tracing, retries, and client behavior dominate many real workloads.

Subscription billing classification and provider acceptance of third-party clients are externally controlled and can change without repository changes. Any deployment that depends on consumer subscription routing should be treated as operationally and commercially less stable than one based on official API contracts.
