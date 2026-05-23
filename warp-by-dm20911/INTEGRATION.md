# Fork Rust de Warp — Mapa de integración

Repo clonado en `warp-src/` (shallow, depth 1, ~500MB).
**No compilado todavía.** Build inicial: 20–40 min, 5–15 GB de artefactos.

## Hallazgos clave

Warp **YA tiene BYOK** (Bring Your Own Key) y soporte multi-provider parcial:

- `crates/ai/src/api_keys.rs` — struct `ApiKeys { google, anthropic, openai, open_router, custom_endpoints: Vec<CustomEndpoint> }`. Persistencia en secure_storage. ✅
- `app/src/ai/llms.rs:97` — enum `LLMProvider { OpenAI, Anthropic, Google, Xai, Unknown }`. Falta `Ollama`/`LAN`.
- `crates/onboarding/src/slides/agent_slide.rs:71` — `OnboardingModelInfo { id, title, icon, requires_upgrade, is_default }`. Es la lista que pinta el picker en el onboarding (slide de selección de agente). 1640 líneas, ya tiene picker expandible con teclado/mouse.
- `app/src/ai/onboarding.rs` — `build_onboarding_models(prefs, app)` arma la lista que ve el usuario. Aquí se inyectan/ordenan los modelos.
- `crates/ai/src/llm_id.rs` — `LLMId` es un `String` newtype. claudedemon puede ser un `LLMId::from("claudedemon")`.

## Conclusión arquitectónica

**No hay que reescribir un trait `LLMProvider` desde cero — ya existe la infra.** Lo que sí toca:

1. Añadir `LLMProvider::Ollama` al enum.
2. Inyectar entradas "virtuales" claudedemon, Ollama LAN al inicio del Vec en `build_onboarding_models`.
3. Mover el `agent_slide` al *primer* slide del onboarding (hoy aparece después del login).
4. Añadir un **dropdown** de cambio de modelo en la barra del bloque AI durante la conversación.
5. Hook de statusline configurable (file → JSON in / string out, igual que Claude Code).

---

## Patch plan ordenado

### Patch 1 — `LLMProvider::Ollama` + icon

**File:** `warp-src/app/src/ai/llms.rs:97-115`

```rust
pub enum LLMProvider {
    OpenAI, Anthropic, Google, Xai,
    Ollama,           // NEW
    ClaudeDemon,      // NEW (alias visual de Anthropic con skip-perms)
    Unknown,
}

impl LLMProvider {
    pub fn icon(&self) -> Option<Icon> {
        match self {
            LLMProvider::Ollama       => Some(Icon::OllamaLogo),     // add icon asset
            LLMProvider::ClaudeDemon  => Some(Icon::ClaudeLogo),
            // ... existing
        }
    }
}
```

Asset: añadir `OllamaLogo` en `crates/warp_core/src/ui/icons.rs` (registrar SVG en `resources/icons/`).

### Patch 2 — Orden claudedemon → claude → gemini → openai → LAN

**File:** `warp-src/app/src/ai/onboarding.rs:25-39`

Reescribir `build_onboarding_models` para:
- Prepend un `OnboardingModelInfo` sintético con `id=LLMId::from("claudedemon-opus")`, `title="Claude Demon (skip-perms)"`, `is_default=true`.
- Append un `OnboardingModelInfo` por modelo Ollama detectado (`ollama list` via `tokio::process::Command`).
- Reordenar el resto: Anthropic → Google → OpenAI → custom_endpoints.

### Patch 3 — Auto-prompt al inicio (no solo onboarding)

Hoy el `agent_slide` solo aparece una vez. Para que **cada apertura** del terminal pregunte:

**File:** buscar `crates/onboarding/src/agent_onboarding_view.rs` y la condición que decide si mostrar (likely en `model.rs` `should_show_*`).

Cambio: añadir setting `always_prompt_provider_on_startup: bool` en `crates/settings`, default `true` para nuestro fork.

### Patch 4 — Dropdown en la conversación

El bloque AI durante una conversación tiene una toolbar. Localizar el componente: como `crates/warpui_core/src/elements/` solo tiene primitivos (container, flex, etc.), la UI de conversación está en una crate cerrada o en `app/src/ai/` (no visible en este shallow clone — `app/` parece tener parte del frontend).

Estrategia:
- Buscar en `app/src/ai/` archivos que rendericen el header del bloque AI (`*conversation*view*`, `*panel*`).
- Añadir un `Dropdown<LLMId>` element que abra un menu con los mismos modelos del onboarding.
- On-change: emit `AgentDevelopmentSettingsEvent::ModelChanged(id)` y persistir en `secure_storage`.

### Patch 5 — Statusline hook configurable

Añadir setting `statusline: Option<StatusLineConfig>` con:
```rust
struct StatusLineConfig {
    command: String,           // path to script
    refresh_interval_ms: u64,  // default 2000
}
```

El runtime ejecuta `command`, le pasa JSON por stdin con:
```json
{"provider": "...", "model": "...", "cwd": "...", "tokens_used": 1234, "cost_usd": 0.42}
```
y renderiza stdout en la barra inferior del terminal. Mismo contrato que Claude Code `~/.claude/statusline-command.sh`.

**File de inserción:** `crates/warp_terminal/src/lib.rs` — donde se renderiza el footer del terminal.

### Patch 6 — Hooks pre/post/on-error a nivel agente

`crates/ai/src/agent/mod.rs` orquesta las acciones. Antes de cada ejecución de tool, llamar `run_hooks("PreToolUse", &context)`. Después, `PostToolUse`. En error, `OnError`.

Config en `crates/settings`: `agent_hooks: HookConfig` con el mismo schema que `examples/hooks.json` del wrapper.

### Patch 7 — Secret scrubbing en outbound

`crates/ai/src/agent/action.rs` (o donde se serializa el request al LLM). Añadir un paso que pase el body por `scrub::redact(&payload)` antes del `http_client.send()`.

Implementación: portar `lib/scrub.sh` a Rust con `regex::RegexSet`.

### Patch 8 — Cost meter + prompt caching

- **Cost:** en el callback de respuesta del LLM, leer `usage.input_tokens` / `output_tokens` / `cache_read_input_tokens` (Anthropic ya los devuelve). Persistir en SQLite vía `crates/persistence` (ya hay diesel + migrations dir).
- **Prompt caching Anthropic:** en el request builder, marcar el `system` block y los últimos 4 `messages` con `cache_control: {"type": "ephemeral"}`. ROI 90% en sesiones largas.

---

## Plan de ejecución sugerido

1. `cd warp-src && cargo build --release` (20–40 min, primera vez).
2. Verificar que el binario corre sin tocar nada.
3. Aplicar Patch 1+2 (mínimo viable, claudedemon + Ollama en la lista).
4. `cargo build` incremental, probar.
5. Patch 5 (statusline) — alto impacto visual, bajo riesgo.
6. Patch 4 (dropdown) — el más complejo, requiere mapear más el `app/src/`.
7. Patch 7 (scrubbing) — fácil port desde wrapper.
8. Patch 8 (cost+caching) — paga solo con prompt caching.
9. Patch 6 (hooks) — diferenciador real.
10. Patch 3 (always prompt) — depende de filosofía del usuario.

## Riesgos / bloqueadores

- **Cierre parcial:** parte de la UI puede estar en una crate no incluida en `DM20911/warp` (Warp tiene componentes propietarios). Si `app/src/ai/conversation_*.rs` no existe, Patch 4 no se puede hacer aquí.
- **Telemetría/auth obligatoria:** Warp probablemente requiere login para arrancar. Hay que cortarlo (`crates/auth`, no encontrado en clone shallow — revisar) para tener modo offline real.
- **Build deps nativas:** `firebase`, `graphql`, `node_runtime`, `metal` (macOS). Requiere Xcode CLT + posiblemente Node.

## Próximo paso

Aprueba `cargo build --release` (gasta 5–15 GB de disco, 30 min) o me detengo aquí con el mapa.
