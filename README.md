# MX Creative Agent Deck · `retamal.xyz` v3 Edition (Windows)

> Turn a **Logitech MX Creative Keypad** (9 LCD keys) into a unified **`retamal.xyz` v3** (`#0A0A0B` / `#111113` / **Signal Pink `#F387A1`** / **Field Green `#43BB8F`**) control surface for **AI coding agents**, a **custom-compiled AgentPad live radar**, **Discord & Soundboard**, and a **Respawn-style World of Warcraft RPG & Raid deck**.

<p align="center">
  <img src="assets/previews/agentpad-live.png" alt="AgentPad Live Board — retamal.xyz v3" width="260" />
  <img src="assets/previews/agentpad-controls.png" alt="AgentPad Steering Controls — retamal.xyz v3" width="260" />
  <img src="assets/previews/wow-character.png" alt="World of Warcraft Personaje & UI RPG" width="260" />
</p>

## What's Inside

- **Bundled & Custom-Themed [AgentPad](agentpad/) (.NET 10 C# Plugin):**
  - Full source included under `agentpad/` (MIT-licensed fork of [rickcrawford/agentpad](https://github.com/rickcrawford/agentpad)) + precompiled **`agentpad/dist/AgentPad.lplug4`** ready for Logi Options+.
  - Styled end-to-end with the **`retamal.xyz` v3** dark system: `#0A0A0B` canvas, `#111113` surface cards, crisp hairline borders, **Signal Pink `#F387A1`** active comets, campfires, steering meters, yarn ball & plugin badge, and **Field Green `#43BB8F`** done/recommended states.
  - Native Windows hooks baked in for **Claude Code**, **Codex CLI**, **Antigravity CLI (`agy`)**, **Cursor** (`workspace_roots` + camelCase events, preserving Logitech's official Cursor hooks), **OpenCode** (`plugins/opencode/agentpad.js`), and **Gemini CLI** + PowerShell 5.1 installer fix.
- **Unified `retamal.xyz` v3 Hardware Deck + Auto-Switching Profiles:**
  - Auto-switches per active window across **Cursor**, **Antigravity**, **Windows Terminal**, **PowerShell**, **Discord**, **Grok Bot**, **Granola**, **Pencil**, and **World of Warcraft**.
  - Fetches official high-resolution logos + extracts native `.exe` icons + renders crisp GDI+ cards framed with `#0A0A0B` / `#111113` / `#27272B` hairlines and `Cascadia Mono` badges.
- **Respawn-Style World of Warcraft 5-Page RPG & Zero-Conflict Raid Deck:**
  - Ornate gold-bevel RPG framing on dark obsidian tiles across **5 pages** (`Personaje & UI`, `Raid & M+`, `Suelo / World Markers`, `Discord & Sound`, `Tools & Web`).
  - **Zero `SendText` chat macros** — uses isolated **`F13`–`F24`** & **`Shift+F13`–`Shift+F21`** keys + hardware scan codes so it can **never** trigger combat spells or leave chat open.

---

## Visual Deck Gallery

<table>
  <tr>
    <td align="center"><img src="assets/previews/agentpad-live.png" width="240" /><br/><b>AgentPad — Live Board</b><br/>Signal Pink Comets & Campfire (v3)</td>
    <td align="center"><img src="assets/previews/agentpad-controls.png" width="240" /><br/><b>AgentPad — Steering Controls</b><br/>Autonomy, Effort, Motion & Setup</td>
    <td align="center"><img src="assets/previews/agents-page2.png" width="240" /><br/><b>General — Page 2</b><br/>AI Agents + OpenCode + Live Radar</td>
  </tr>
  <tr>
    <td align="center"><img src="assets/previews/wow-character.png" width="240" /><br/><b>WoW — Page 1 (RPG)</b><br/>Mount, Hearth, Map, Bags, Talents & LFG</td>
    <td align="center"><img src="assets/previews/wow-raid.png" width="240" /><br/><b>WoW — Page 2 (Raid & M+)</b><br/>Ready, Pull 10s, Target Marks, Hero & Pot</td>
    <td align="center"><img src="assets/previews/wow-world-markers.png" width="240" /><br/><b>WoW — Page 3 (World Markers)</b><br/>All 8 Ground Pillars + Clear (Shift+F13-F21)</td>
  </tr>
  <tr>
    <td align="center"><img src="assets/previews/wow-discord.png" width="240" /><br/><b>WoW — Page 4</b><br/>Discord Call & Soundboard In-Game</td>
    <td align="center"><img src="assets/previews/wow-tools.png" width="240" /><br/><b>WoW — Page 5</b><br/>Wowhead, Raider.IO, Logs, Sims & Clip</td>
    <td align="center"><img src="assets/previews/general-page1.png" width="240" /><br/><b>General — Page 1</b><br/>Apps & Windows Controls</td>
  </tr>
  <tr>
    <td align="center"><img src="assets/previews/discord-call.png" width="240" /><br/><b>Discord — Page 1</b><br/>Voice Call, Soundboard & Quick Switch</td>
    <td align="center"><img src="assets/previews/discord-soundboard.png" width="240" /><br/><b>Discord — Page 2</b><br/>Dedicated Soundboard Slots</td>
    <td align="center"><img src="assets/previews/cursor-git.png" width="240" /><br/><b>Cursor — Page 3</b><br/>Git & PR Prompt Macros</td>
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
    SLOTS --> AP["AgentPad Plugin (retamal.xyz v3 Build)"]
    AP --> PAD["MX Creative Keypad: Page 2 [Live] & Page 4 [Monitor Live]"]
    CUR -->|official plugin| CPLUG["Cursor Profile: Page 4 Live Controls"]
```

---

## Quick Start (Windows)

### Prerequisites
- **Windows 10 / 11** with **Logi Options+** installed and an **MX Creative Keypad** (`Loupedeck70`).
- **Node.js** (for lossless JSON merging of `hooks.json` and MCP configs).
- **.NET 10 SDK** (only needed if recompiling `agentpad/` from source — precompiled `agentpad/dist/AgentPad.lplug4` is already included).

### 1-Command Build & Install

```powershell
git clone https://github.com/unrealretamal/mx-creative-agent-deck.git
cd mx-creative-agent-deck
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
```

### Useful Commands

```powershell
# Recompile AgentPad (runs all 33 unit tests, regenerates Signal Pink icons, packs AgentPad.lplug4)
powershell -ExecutionPolicy Bypass -File .\scripts\build-agentpad.ps1 -InstallPlugin

# Install profiles only (skip recompiling C# plugin)
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -SkipAgentPadBuild

# Build everything locally without touching Logi Options+
powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1 -BuildOnly
```

---

## World of Warcraft Keybindings (Zero Chat / Zero Accidental Spells)

| Page | Key | Signal | Recommended WoW Binding / Macro |
| :--- | :--- | :--- | :--- |
| **Page 1 (Personaje & UI)** | Montura / Piedra Hogar | `F13` / `F22` | Summon Favorite Mount · Hearthstone |
| **Page 1 (Personaje & UI)** | Mapa / Bolsas / PJ / Talentos / Diario / Grupo / Foto UI | `M` / `B` / `C` / `N` / `Shift+J` / `I` / `Alt+Z` | Native WoW UI panels (Windows hardware scan codes) |
| **Page 2 (Raid & M+)** | Ready / Pull 10s / Reload | `F14` / `F15` / `F16` | `/readycheck` · `/countdown 10` · `/reload` |
| **Page 2 (Raid & M+)** | Calavera / Cruz / Luna / Sin Marca | `F17`–`F20` | Native *Options → Keybindings → Target Markers* |
| **Page 2 (Raid & M+)** | Hero / Lust · Poción / Piedra | `F23` / `F24` | Heroism/Bloodlust · Combat Potion / Healthstone |
| **Page 3 (World Markers)** | `WM1`–`WM8` + `CLR` | `Shift+F13`–`Shift+F21` | `/wm [@cursor] 1` .. `/wm [@cursor] 8` + `/cwm all` |

---

## Discord & Soundboard Keybinds

- **Inside Discord:** Mute (`Ctrl+Shift+M`), Deafen (`Ctrl+Shift+D`), Open Soundboard (`Ctrl+Shift+B`), Quick Switch (`Ctrl+K`), Prev/Next Channel (`Alt+Up/Down`).
- **In-Game (WoW Page 4):** Discord Soundboard Overlay (`Ctrl+\``), Jump to Discord, plus bind once in **Discord → Settings → Keybinds**: `Toggle Mute` (`Ctrl+Alt+F10`), `Toggle Deafen` (`Ctrl+Alt+F11`), `Disconnect` (`Ctrl+Alt+F12`). Individual soundboard slots (`Maricarmen! SFX` + `Sound 2..6`) send `Ctrl+Alt+F1`–`Ctrl+Alt+F6` for Soundpad / Voicemod.

---

## Repository Layout

```text
mx-creative-agent-deck/
├── agentpad/                   # Bundled & themed AgentPad C#/.NET 10 plugin + hooks + dist/AgentPad.lplug4
├── assets/previews/            # 3x3 rendered hardware deck & AgentPad previews
├── plugins/opencode/
│   └── agentpad.js             # Zero-dependency live AgentPad plugin for OpenCode
└── scripts/
    ├── install.ps1             # One-command full build & installer
    ├── build-agentpad.ps1      # Tests, compiles, packs & installs custom AgentPad.lplug4
    ├── fetch-logos.ps1         # Downloads official high-res PNG logos locally
    ├── build-profiles.ps1      # Portable Loupedeck70 + .lp5 profile & GDI+ icon generator
    ├── install-profiles.ps1    # Timestamped backup + profile deployment + service restart
    ├── setup-agent-hooks.ps1   # Live AgentPad hooks for Cursor & OpenCode + MCP wiring
    └── generate-previews.ps1   # Composites 90x90 key PNGs into 3x3 deck preview cards
```

## Credits & License

- Live hardware agent telemetry & base plugin by [rickcrawford/agentpad](https://github.com/rickcrawford/agentpad) (MIT License, preserved in [`agentpad/LICENSE`](agentpad/LICENSE)).
- App-aware developer keypad workflow structure inspired by [conniexu444/logitech-mx-keypad-workflows](https://github.com/conniexu444/logitech-mx-keypad-workflows).
- Visual theme (`#0A0A0B`, `#111113`, Signal Pink `#F387A1`, Field Green `#43BB8F`) from `retamal.xyz` v3.
- MIT License — see [LICENSE](LICENSE).
