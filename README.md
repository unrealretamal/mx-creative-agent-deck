# MX Creative Agent Deck (Windows)

> Turn a **Logitech MX Creative Keypad** (9 LCD keys) into a full-color, app-aware **AI coding agent control surface, live multi-agent radar, and World of Warcraft Raid deck** on Windows — with zero `.NET SDK` compilation required.

<p align="center">
  <img src="assets/previews/agents-page2.png" alt="AI Coding Agents Launcher" width="260" />
  <img src="assets/previews/wow-raid.png" alt="World of Warcraft Raid & M+" width="260" />
  <img src="assets/previews/cursor-git.png" alt="Cursor Git & PR Macros" width="260" />
</p>

## Why this exists

Most community MX Creative Console setups are macOS-only (AppleScript + Swift). This project brings a **100% native Windows** workflow engine to **Logi Options+ (`Loupedeck70`)** that:

- **Fetches official high-resolution logos** + extracts native `.exe` icons + renders crisp GDI+ full-color emblems (no generic monochrome wireframes).
- **Auto-switches profiles per active window** across **Cursor**, **Antigravity**, **Windows Terminal**, **PowerShell**, **Discord**, **Grok Bot**, **Granola**, **Pencil**, and **World of Warcraft**.
- **Monitors ALL your live AI coding agents in one place** via [AgentPad](https://github.com/rickcrawford/agentpad) — adding native live hooks for **Cursor** (`~/.cursor/hooks.json`, preserving Logitech's official Cursor hooks) and **OpenCode** (`~/.config/opencode/plugins/agentpad.js`) alongside **Claude Code**, **Codex CLI**, and **Antigravity CLI (`agy`)**.
- **Zero-conflict World of Warcraft Raid & Mythic+ deck** — uses isolated Windows **`F13`–`F20`** & **`Shift+F13`–`Shift+F21`** keys (never `SendText` chat typing, so it can NEVER accidentally trigger spells or leave chat open!). Dedicated **Mount**, **Ready Check**, **Pull 10s**, **Target Markers**, and all **8 World Markers + Clear Ground Markers** (`WM1`–`WM8`, `CLR`). 100% Blizzard-safe.
- **Always backs up first** — every install creates a timestamped backup of `Loupedeck70` + portable `.lp5` profile exports in `Downloads\MXCreativeAgentDeck\`.

---

## Visual Deck Gallery

<table>
  <tr>
    <td align="center"><img src="assets/previews/general-page1.png" width="240" /><br/><b>General — Page 1</b><br/>Apps & Windows Controls</td>
    <td align="center"><img src="assets/previews/agents-page2.png" width="240" /><br/><b>General — Page 2</b><br/>AI Agents + OpenCode + Live Radar</td>
    <td align="center"><img src="assets/previews/gaming-page3.png" width="240" /><br/><b>General — Page 3</b><br/>Gaming & Media</td>
  </tr>
  <tr>
    <td align="center"><img src="assets/previews/wow-raid.png" width="240" /><br/><b>WoW — Page 1</b><br/>Mount, Ready, Pull & Target Marks (F13-F20)</td>
    <td align="center"><img src="assets/previews/wow-world-markers.png" width="240" /><br/><b>WoW — Page 2</b><br/>All 8 World Markers + Clear (Shift+F13-F21)</td>
    <td align="center"><img src="assets/previews/wow-discord.png" width="240" /><br/><b>WoW — Page 3</b><br/>Discord Call & Soundboard In-Game</td>
  </tr>
  <tr>
    <td align="center"><img src="assets/previews/wow-tools.png" width="240" /><br/><b>WoW — Page 4</b><br/>Web Tools, CurseForge & NVIDIA Clip</td>
    <td align="center"><img src="assets/previews/discord-call.png" width="240" /><br/><b>Discord — Page 1</b><br/>Voice Call, Soundboard & Quick Switch</td>
    <td align="center"><img src="assets/previews/discord-soundboard.png" width="240" /><br/><b>Discord — Page 2</b><br/>Dedicated Soundboard Slots</td>
  </tr>
  <tr>
    <td align="center"><img src="assets/previews/cursor-git.png" width="240" /><br/><b>Cursor — Page 3</b><br/>Git & PR Prompt Macros</td>
    <td align="center"><img src="assets/previews/cursor-live.png" width="240" /><br/><b>Cursor — Page 4</b><br/>Official Logitech Live Plugin</td>
    <td align="center"><b>+ Auto-Switching Profiles</b><br/><br/>Antigravity · Windows Terminal<br/>PowerShell · Grok Bot<br/>Granola · Pencil</td>
  </tr>
</table>

---

## Live Multi-Agent Architecture

```mermaid
flowchart LR
    CC["Claude Code / Codex / agy"] -->|hooks| AS["~/.agentboard/bin/agent-status.ps1"]
    CUR["Cursor IDE Agents"] -->|"~/.cursor/hooks.json (preserves Logi hooks)"| AS
    OC["OpenCode CLI"] -->|"~/.config/opencode/plugins/agentpad.js"| SLOTS["~/.agentboard/slots/*.json"]
    AS --> SLOTS
    SLOTS --> AP["AgentPad Plugin (Logi Options+)"]
    AP --> PAD["MX Creative Keypad: Page 2 [Live] & Page 4 [Monitor Live]"]
    CUR -->|official plugin| CPLUG["Cursor Profile: Page 4 Live Controls"]
```

### Supported Live Agents

| Agent | How it reports live state | Focus on key press | Interactive MCP (`ask`/`confirm`) |
| :--- | :--- | :---: | :---: |
| **Claude Code** | Native AgentPad hooks | ✅ | ✅ |
| **OpenAI Codex CLI** | Native AgentPad hooks | ✅ | ✅ |
| **Antigravity CLI (`agy`)** | Native AgentPad hooks | ✅ | ✅ |
| **Cursor IDE** | `~/.cursor/hooks.json` (`workspace_roots` + camelCase patch) + Official Logitech Cursor plugin | ✅ | ✅ |
| **OpenCode** | Zero-dependency ESM plugin (`plugins/opencode/agentpad.js`) | ✅ | ✅ |

---

## Quick Start (Windows)

### Prerequisites
- **Windows 10 / 11** with **Logi Options+** installed and an **MX Creative Keypad** (`Loupedeck70`).
- **Node.js** (used for lossless JSON merging of `hooks.json` and MCP configs).
- *(Recommended for live agent monitoring)* Install [AgentPad](https://github.com/rickcrawford/agentpad) first, and optionally the official **Cursor** plugin from the Logi Options+ Marketplace.

### 1-Command Install

```powershell
git clone https://github.com/unrealretamal/mx-creative-agent-deck.git
cd mx-creative-agent-deck
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

This automatically:
1. Downloads official high-resolution logos to `.cache/logos/` (never committed to git).
2. Builds all 9 `Loupedeck70` profiles (Default 4-page General + 8 auto-switching app profiles) and `.lp5` archives into `stage/`.
3. Creates a full timestamped backup of your current `Loupedeck70` profiles in `Downloads\MXCreativeAgentDeck\backup-<timestamp>\`, installs the new profiles, and cleanly restarts `LogiPluginService`.
4. Patches `~/.agentboard/bin/agent-status.ps1` for Cursor `workspace_roots`, merges Cursor live hooks into `~/.cursor/hooks.json` without overwriting Logitech's official hooks, installs `plugins/opencode/agentpad.js`, and registers the `agentpad` MCP server.

### Useful Flags

```powershell
# Only build profiles & .lp5 files without touching Logi Options+
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -BuildOnly

# Skip wiring Cursor/OpenCode hooks & MCP
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -SkipHooks

# Regenerate 3x3 README preview mockups from your latest build
powershell -ExecutionPolicy Bypass -File .\scripts\generate-previews.ps1 -StageDir .\stage -OutDir .\assets\previews
```

---

## Why World of Warcraft Uses `F13`–`F21` (Zero Chat / Zero Accidental Spells)

Typing `/readycheck` or `/tm 8` via macro `SendText` in WoW is fragile: any timing hiccup sends raw letters (`r`, `e`, `a`, `8`, `1`, `0`) straight into your combat keybinds and casts unintended spells or leaves chat open.

Instead, this WoW deck uses **zero `SendText`** — only isolated **`F13`–`F20`** and **`Shift+F13`–`Shift+F21`** keys (which don't exist on physical keyboards, so they never conflict with `WASD`, spells, or Windows):

| Page | Key | Signal | Recommended WoW Binding / Macro |
| :--- | :--- | :--- | :--- |
| **Page 1 (Montura & Raid)** | Montura | `F13` | Summon Favorite Mount (or mount macro) |
| **Page 1** | Ready / Pull 10s / Reload | `F14` / `F15` / `F16` | `/readycheck` · `/countdown 10` · `/reload` |
| **Page 1** | Calavera / Cruz / Luna / Sin Marca | `F17`–`F20` | Native *Options → Keybindings → Target Markers* |
| **Page 2 (World Markers)** | `WM1`–`WM8` + `CLR` | `Shift+F13`–`Shift+F21` | `/wm [@cursor] 1` .. `/wm [@cursor] 8` + `/cwm all` |

> Tip: Use `/wm [@cursor] 1`..`8` on a hidden WoW action bar so tapping any ground marker key on the Keypad drops the pillar **instantly under your mouse cursor** in 0 ms!

---

## Discord & Soundboard Keybinds (In-Game & Call)

- **Work out of the box inside Discord:** Mute (`Ctrl+Shift+M`), Deafen (`Ctrl+Shift+D`), Open Soundboard (`Ctrl+Shift+B`), Quick Switch (`Ctrl+K`), Prev/Next Channel (`Alt+Up/Down`).
- **Work while inside WoW (Page 4 — `Discord & Sound`):**
  - Open Discord Soundboard Overlay (`Ctrl+``)
  - WoW Yell macro (`/y Hasta luego, Maricarmen!`)
  - Jump to Discord (`Discord.exe`)
  - For background call controls while WoW is focused, bind these 3 conflict-free global shortcuts once in **Discord → Settings → Keybinds**:
    - `Toggle Mute` → `Ctrl+Alt+F10`
    - `Toggle Deafen` → `Ctrl+Alt+F11`
    - `Disconnect` → `Ctrl+Alt+F12`
  - Individual soundboard slots (`Maricarmen! SFX` + `Sound 2..6`) send `Ctrl+Alt+F1` through `Ctrl+Alt+F6` — ready to map 1-tap in **Soundpad** (Steam) or **Voicemod** (since Discord does not natively allow per-sound global hotkeys).

---

## Repository Layout

```text
mx-creative-agent-deck/
├── assets/previews/            # 3x3 rendered hardware deck previews
├── plugins/opencode/
│   └── agentpad.js             # Zero-dependency live AgentPad plugin for OpenCode
└── scripts/
    ├── install.ps1             # One-command full installer
    ├── fetch-logos.ps1         # Downloads official high-res PNG logos locally
    ├── build-profiles.ps1      # Portable Loupedeck70 + .lp5 profile & GDI+ icon generator
    ├── install-profiles.ps1    # Timestamped backup + profile deployment + service restart
    ├── setup-agent-hooks.ps1   # Live AgentPad hooks for Cursor & OpenCode + MCP wiring
    └── generate-previews.ps1   # Composites 90x90 key PNGs into 3x3 deck preview cards
```

## Credits & Inspiration

- Live hardware agent telemetry powered by [rickcrawford/agentpad](https://github.com/rickcrawford/agentpad).
- App-aware developer keypad workflow structure inspired by [conniexu444/logitech-mx-keypad-workflows](https://github.com/conniexu444/logitech-mx-keypad-workflows).

## License

MIT — see [LICENSE](LICENSE). All third-party product names, icons, and trademarks belong to their respective owners and are fetched locally at install time.
