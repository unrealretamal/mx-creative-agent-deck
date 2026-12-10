import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const SLOTS_DIR = path.join(
  process.env.AGENTPAD_HOME || path.join(os.homedir(), ".agentboard"),
  "slots"
);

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

    const projectDir = cwd || process.cwd();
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

export const AgentPadPlugin = async ({ directory }) => {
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
      const sid = input?.sessionID || input?.sessionId || activeSessionId;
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
      const sid = input?.sessionID || input?.sessionId || activeSessionId;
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
      const props = event.properties || {};
      const sid =
        props.sessionID ||
        props.sessionId ||
        props.info?.id ||
        activeSessionId;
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
          writeSlot({ sessionId: sid, cwd, state: "done", eventName: event.type, detail: "" });
          break;
        case "session.error":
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

export default AgentPadPlugin;
