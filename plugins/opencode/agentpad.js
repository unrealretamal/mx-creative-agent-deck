import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const SLOTS_DIR = path.join(
  process.env.AGENTPAD_HOME || path.join(os.homedir(), ".agentboard"),
  "slots"
);

const OWNER_KEY = Symbol.for("agentpad.opencode.v2.owners");
const SEEN_EVENTS_KEY = Symbol.for("agentpad.opencode.v2.seenEvents");

function clean(value) {
  if (value == null) return "";
  return String(value).replace(/[\r\n\t]+/g, " ").trim().slice(0, 160);
}

function safeKey(value) {
  return String(value || `opencode-${process.pid}`).replace(/[^A-Za-z0-9_.-]/g, "_");
}

function ensureDir() {
  try {
    fs.mkdirSync(SLOTS_DIR, { recursive: true });
  } catch {}
}

function writeSlot({ sessionId, cwd, state, eventName, detail, beat = false }) {
  try {
    ensureDir();
    const key = safeKey(`opencode-${sessionId || process.pid}`);
    const filePath = path.join(SLOTS_DIR, `${key}.json`);
    const now = Math.floor(Date.now() / 1000);

    let prev = null;
    try {
      if (fs.existsSync(filePath)) {
        prev = JSON.parse(fs.readFileSync(filePath, "utf8"));
      }
    } catch {}

    const prevState = prev?.state || "";
    let beats = Array.isArray(prev?.beats)
      ? prev.beats.filter((b) => Number(b) > now - 120)
      : [];
    if (beat) beats.push(now);
    if (beats.length > 24) beats = beats.slice(-24);

    const projectDir = cwd || prev?.cwd || process.cwd();
    const payload = {
      tool: "opencode",
      kind: "session",
      session: `opencode-${sessionId || process.pid}`,
      agent: "",
      agent_type: "",
      project: clean(path.basename(projectDir)) || "opencode",
      cwd: projectDir,
      state,
      event: eventName || state,
      detail: clean(detail) || (state === prevState ? prev?.detail || "" : ""),
      tty: "",
      pid: process.pid,
      ts: now,
      since: state === prevState && prev?.since ? prev.since : now,
      beats,
    };

    const tmpPath = path.join(
      SLOTS_DIR,
      `.tmp.oc.${process.pid}.${Math.random().toString(36).slice(2, 10)}`
    );
    fs.writeFileSync(tmpPath, JSON.stringify(payload), "utf8");
    fs.renameSync(tmpPath, filePath);
  } catch {}
}

function removeSlot(sessionId) {
  try {
    const key = safeKey(`opencode-${sessionId || process.pid}`);
    const filePath = path.join(SLOTS_DIR, `${key}.json`);
    if (fs.existsSync(filePath)) fs.unlinkSync(filePath);
  } catch {}
}

function extractSessionId(obj, fallback) {
  return (
    obj?.sessionID ||
    obj?.sessionId ||
    obj?.context?.sessionID ||
    obj?.context?.sessionId ||
    obj?.data?.sessionID ||
    obj?.data?.sessionId ||
    obj?.data?.info?.id ||
    obj?.properties?.sessionID ||
    obj?.properties?.sessionId ||
    obj?.properties?.info?.id ||
    fallback
  );
}

function disposeRegistration(registration) {
  try {
    if (!registration) return;
    if (typeof registration === "function") {
      registration();
      return;
    }
    if (typeof registration.dispose === "function") {
      const res = registration.dispose();
      if (res && typeof res.catch === "function") res.catch(() => {});
    }
  } catch {}
}

// ── OpenCode v2 plugin runtime (OpenCode >= 2.x) ────────────────────────────
async function setupV2(ctx) {
  const defaultDir = ctx?.location?.directory || process.cwd();
  const owners = (globalThis[OWNER_KEY] ||= new Map());
  const seenEvents = (globalThis[SEEN_EVENTS_KEY] ||= new Set());

  const previous = owners.get(defaultDir);
  if (previous && typeof previous.cleanup === "function") {
    try {
      previous.cleanup();
    } catch {}
  }

  let active = true;
  const abortController = new AbortController();
  const registrations = [];
  const sessionDirs = new Map();
  let lastSessionId = null;

  const track = async (pending) => {
    if (!pending) return;
    const reg = await pending;
    if (!active) {
      disposeRegistration(reg);
      return;
    }
    registrations.push(reg);
  };

  const resolveDir = (sid, candidateDir) => {
    if (candidateDir && typeof candidateDir === "string") {
      if (sid) sessionDirs.set(sid, candidateDir);
      return candidateDir;
    }
    if (sid && sessionDirs.has(sid)) return sessionDirs.get(sid);
    return defaultDir;
  };

  const updateSession = (sid, { cwd, state, eventName, detail = "", beat = false }) => {
    if (!sid) return;
    lastSessionId = sid;
    const dir = resolveDir(sid, cwd);
    writeSlot({ sessionId: sid, cwd: dir, state, eventName, detail, beat });
  };

  const handleV2Event = (event) => {
    if (!active || !event?.type) return;
    if (event.id) {
      if (seenEvents.has(event.id)) return;
      seenEvents.add(event.id);
      if (seenEvents.size > 500) {
        const first = seenEvents.values().next().value;
        if (first !== undefined) seenEvents.delete(first);
      }
    }
    const data = event.data || event.properties || {};
    const sid = extractSessionId(event, null);
    const dir = event.location?.directory || data.directory || data.cwd;

    switch (event.type) {
      case "session.created":
        if (sid) updateSession(sid, { cwd: dir, state: "idle", eventName: event.type });
        break;

      case "session.execution.started":
      case "session.execution.running":
      case "session.busy":
        if (sid) updateSession(sid, { cwd: dir, state: "running", eventName: event.type, beat: true });
        break;

      case "session.execution.succeeded":
      case "session.idle":
        if (sid) updateSession(sid, { cwd: dir, state: "done", eventName: event.type });
        break;

      case "session.execution.failed":
      case "session.error":
        if (sid) {
          updateSession(sid, {
            cwd: dir,
            state: "error",
            eventName: event.type,
            detail: data.error?.message || data.error?.name || data.message || data.reason || "error",
          });
        }
        break;

      case "session.execution.interrupted":
        if (!sid) break;
        if (data.reason === "shutdown") {
          removeSlot(sid);
          sessionDirs.delete(sid);
        } else {
          updateSession(sid, {
            cwd: dir,
            state: "done",
            eventName: event.type,
            detail: data.reason || "interrupted",
          });
        }
        break;

      case "session.status": {
        if (!sid) break;
        const st = data.status?.type || data.status;
        if (st === "busy" || st === "running") {
          updateSession(sid, { cwd: dir, state: "running", eventName: event.type, beat: true });
        } else if (st === "idle") {
          updateSession(sid, { cwd: dir, state: "done", eventName: event.type });
        } else if (st === "retry") {
          updateSession(sid, {
            cwd: dir,
            state: "error",
            eventName: event.type,
            detail: data.status?.message || "retrying",
          });
        }
        break;
      }

      case "permission.asked":
      case "permission.requested":
      case "permission.updated":
      case "question.asked":
        if (sid) {
          updateSession(sid, {
            cwd: dir,
            state: "needs_you",
            eventName: event.type,
            detail: data.title || data.action || data.permission || data.type || data.question || "needs approval",
          });
        }
        break;

      case "permission.replied":
      case "permission.resolved":
      case "question.replied":
        if (sid) updateSession(sid, { cwd: dir, state: "running", eventName: event.type, beat: true });
        break;

      case "session.deleted":
        if (sid) {
          removeSlot(sid);
          sessionDirs.delete(sid);
        }
        break;

      case "global.disposed":
        for (const id of sessionDirs.keys()) removeSlot(id);
        sessionDirs.clear();
        break;
    }
  };

  const cleanup = () => {
    if (!active) return;
    active = false;
    abortController.abort();
    for (const reg of registrations.splice(0)) {
      disposeRegistration(reg);
    }
    if (owners.get(defaultDir) === owner) {
      owners.delete(defaultDir);
    }
  };

  const owner = { cleanup };
  owners.set(defaultDir, owner);

  try {
    if (ctx?.session?.hook) {
      await track(
        ctx.session.hook("context", (event) => {
          if (!active) return;
          const sid = extractSessionId(event, lastSessionId);
          if (sid) {
            updateSession(sid, {
              cwd: event?.location?.directory,
              state: "running",
              eventName: "session.context",
              detail: "thinking",
              beat: true,
            });
          }
        })
      );
    }

    if (ctx?.tool?.hook) {
      await track(
        ctx.tool.hook("execute.before", (event) => {
          if (!active) return;
          const sid = extractSessionId(event, lastSessionId);
          if (sid) {
            updateSession(sid, {
              state: "running",
              eventName: "tool.execute.before",
              detail: event?.tool || "tool",
              beat: true,
            });
          }
        })
      );
      await track(
        ctx.tool.hook("execute.after", (event) => {
          if (!active) return;
          const sid = extractSessionId(event, lastSessionId);
          if (sid) {
            updateSession(sid, {
              state: "running",
              eventName: "tool.execute.after",
              detail: event?.tool || "",
              beat: true,
            });
          }
        })
      );
    }

    if (ctx?.permission?.hook) {
      await track(
        ctx.permission.hook("evaluate", (event) => {
          if (!active) return;
          if (event?.effect === "ask") {
            const sid = extractSessionId(event, lastSessionId);
            if (sid) {
              updateSession(sid, {
                state: "needs_you",
                eventName: "permission.evaluate",
                detail: event?.action || event?.permission || "needs approval",
              });
            }
          }
        })
      );
    }

    if (active && ctx?.event?.subscribe) {
      const stream = ctx.event.subscribe({ signal: abortController.signal });
      if (stream && typeof stream[Symbol.asyncIterator] === "function") {
        void (async () => {
          try {
            for await (const event of stream) {
              if (!active) return;
              try {
                handleV2Event(event);
              } catch {}
            }
          } catch {}
        })();
      }
    }
  } catch (err) {
    cleanup();
    throw err;
  }

  return cleanup;
}

// ── OpenCode v1 plugin fallback (legacy OpenCode 1.x) ───────────────────────
export const AgentPadPlugin = async ({ directory } = {}) => {
  const cwd = directory || process.cwd();
  let activeSessionId = `pid-${process.pid}`;

  writeSlot({
    sessionId: activeSessionId,
    cwd,
    state: "idle",
    eventName: "session.start",
    detail: "",
  });

  process.once("exit", () => removeSlot(activeSessionId));

  return {
    "tool.execute.before": async (input) => {
      const sid = extractSessionId(input, activeSessionId);
      activeSessionId = sid;
      writeSlot({
        sessionId: sid,
        cwd,
        state: "running",
        eventName: "tool.execute.before",
        detail: input?.tool || "tool",
        beat: true,
      });
    },
    "permission.ask": async (input) => {
      const sid = extractSessionId(input, activeSessionId);
      activeSessionId = sid;
      writeSlot({
        sessionId: sid,
        cwd,
        state: "needs_you",
        eventName: "permission.ask",
        detail: input?.title || input?.type || "permission",
      });
    },
    event: async ({ event }) => {
      if (!event?.type) return;
      const props = event.properties || event.data || {};
      const sid = extractSessionId(event, activeSessionId);
      if (sid) activeSessionId = sid;

      switch (event.type) {
        case "session.created":
          writeSlot({ sessionId: sid, cwd, state: "idle", eventName: event.type, detail: "" });
          break;
        case "session.status": {
          const st = props.status?.type || props.status;
          if (st === "busy" || st === "running") {
            writeSlot({ sessionId: sid, cwd, state: "running", eventName: event.type, detail: "", beat: true });
          } else if (st === "idle") {
            writeSlot({ sessionId: sid, cwd, state: "done", eventName: event.type, detail: "" });
          } else if (st === "retry") {
            writeSlot({ sessionId: sid, cwd, state: "error", eventName: event.type, detail: props.status?.message || "retrying" });
          }
          break;
        }
        case "session.idle":
        case "session.execution.succeeded":
          writeSlot({ sessionId: sid, cwd, state: "done", eventName: event.type, detail: "" });
          break;
        case "session.error":
        case "session.execution.failed":
          writeSlot({
            sessionId: sid,
            cwd,
            state: "error",
            eventName: event.type,
            detail: props.error?.name || props.error?.message || "error",
          });
          break;
        case "permission.updated":
        case "permission.asked":
          writeSlot({
            sessionId: sid,
            cwd,
            state: "needs_you",
            eventName: event.type,
            detail: props.title || props.type || "needs approval",
          });
          break;
        case "session.deleted":
          removeSlot(sid);
          break;
      }
    },
  };
};

const plugin = {
  id: "agentpad",
  setup: (context) => setupV2(context),
  server: (input) => AgentPadPlugin(input),
};

export default plugin;
