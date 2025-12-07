# HypeBrut Antigravity Shell ⚡️

> **Est. 2025** | *Agentic Runtime Environment* | [Status: **Operational**]

Welcome to the **Antigravity Shell**, a next-generation command interception and control layer designed for autonomous agents. This environment bridges the gap between raw POSIX shells and structured, LLM-driven execution contexts.

---

## 🔮 Core Architecture

The shell operates as a **Man-in-the-Middle (MITM)** between the agent's intent and the underlying OS execution.

```mermaid
graph LR
    A[Agent Intent] -->|JSON| B(Run Headless);
    B -->|Source| C{Init.sh};
    C -->|Load| D[Lib: Hooks];
    C -->|Load| E[Lib: Async];
    C -->|Load| F[Lib: Commands];
    D -->|Trap| G[Bash PreExec];
    G -->|Log| H((Telemetry & JSON Logs));
```

## 📂 Structure

The system is modularized for clarity and "self-healing" robustness:

- **`run-headless.sh`**: The primary entrypoint. Handles environment sanitization, permission healing (`chmod +x` self-repair), and launches the interactive shell wrapper.
- **`run-app.sh`**: Launch vector for the GUI application, injecting telemetry scopes.
- **`init.sh`**: The `rc` file sourced by every agent shell instance. It bootstraps the environment.
- **`lib/`**:
  - **`hooks.sh`**: Low-level traps (`DEBUG`, `PROMPT_COMMAND`) to capture command execution times and outputs.
  - **`async.sh`**: Utilities to fire-and-forget long-running processes without hanging the agent's main loop.
  - **`commands.sh`**: JSON-aware shims for common tools (`ls`, `grep`, `cat`) to provide structured output to the LLM.

## 🚀 Key Features

### 1. Self-Healing Permissions

Every entrypoint check automatically recurses and fixes executable permissions (`chmod +x`), ensuring the agent never gets locked out of its own toolkit.

### 2. Structured JSON Telemetry

Standard utilities are wrapped to emit JSON when `AG_JSON_OUTPUT=1`, allowing the agent to parse filesystems and logs deterministically without regex guessing.

### 3. Async Command Handling

Heavy operations are offloaded to background jobs with structured logging, preventing the "Active" agent loop from deadlocking on `STDOUT` reads.

---

*Verified for HypeBrut Stack v2.0.*
