// Photographs the two product views of gallery pictures 1 and 3 on a local demo stack:
// the Inbox's "Agent work" tab and the Decisions list, with made-up data only.
//
//   GENOS_PLATFORM_DIR=... GENOS_{API,FRONTEND,SOCKETS,COLLAB}_DIR=... VIDEO_PORT_BASE=9760 \
//       node capture.mjs            # writes shots/agent-work.png and shots/decisions.png
//   ... node capture.mjs --down     # takes the stack down
//
// Needs `npm run setup` in genos-platform/video. Add `AGENT_QUESTIONS: "true"` to the api's
// product switches in video/stack/docker-compose.yml: without it nothing is under "Needs you".
// An app is connected through Genos's own approval page and writes through the real MCP tools.
// No AI takes part, and the stack holds no key.
import fs from "node:fs";
import path from "node:path";

const platform = process.env.GENOS_PLATFORM_DIR;
if (!platform) throw new Error("Set GENOS_PLATFORM_DIR to a genos-platform checkout");
const video = (file) => import(path.join(platform, "video", file));
const { buildFrontend, config, djangoShell, down, resetLimits, serve, up } =
    await video("lib/stack.mjs");
const { askToConnect } = await video("lib/connect.mjs");
const { chromium } = await video("node_modules/playwright-core/index.mjs");

const cfg = config();
if (process.argv.includes("--down")) {
    down(cfg);
    process.exit(0);
}
const OUT = path.resolve(process.env.OUT_DIR || path.join(import.meta.dirname, "shots"));
const PASSWORD = "local-film-only";
const ZONE = process.env.SHOT_ZONE || "Europe/London";
fs.mkdirSync(OUT, { recursive: true });

const dist = buildFrontend(cfg);
const web = await serve(dist, cfg.base);
up(cfg);
resetLimits(cfg);

const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH });
const context = await browser.newContext({
    viewport: { width: 1280, height: 800 },
    deviceScaleFactor: 2,
    locale: "en-US",
    // A zone where it is daytime now, so that "today" and the clock times read well.
    timezoneId: ZONE,
    colorScheme: "light",
});
await context.route(
    (url) => /^https?:$/.test(url.protocol) && url.hostname !== "localhost",
    (route) => route.abort(),
);
// The demo's token lives long: the app's renewal timer must not overflow (as in video/lib).
await context.addInitScript(() => {
    const later = window.setTimeout.bind(window);
    window.setTimeout = (fn, ms, ...rest) => later(fn, Math.min(ms ?? 0, 2 ** 31 - 1), ...rest);
});
const page = await context.newPage();
const shoot = (name, options) => page.screenshot({ path: path.join(OUT, name), ...options });

/** Runs Python in the local api's Django shell. */
function django(code) {
    const file = path.join(cfg.work, "capture.py");
    fs.writeFileSync(file, code);
    return djangoShell(cfg, file);
}

try {
    await page.goto(`${cfg.web}/signin?lang=en`);
    await page.getByRole("button", { name: /demo/i }).first().click();
    await page.waitForURL((u) => !/signin/.test(String(u)), { timeout: 240_000 });
    await page.waitForTimeout(6000);
    const userId = await page.evaluate(() => localStorage.getItem("userId"));

    // Genos asks for the password before an app is connected, and a demo visitor has none.
    const printed = django(`from django.contrib.auth import get_user_model
from origin.models.note.task_note_models import TaskNoteMaster
user = get_user_model().objects.get(pk="${userId}")
user.set_password("${PASSWORD}")
user.save()
note = TaskNoteMaster.objects.filter(owner=user, title__startswith="Decision: launch on").latest("note_id")
print("EMAIL", user.email)
print("NOTE", note.note_id, note.project_id)
print("TITLE", note.title)
`);
    const email = /EMAIL (\S+)/.exec(printed)?.[1];
    const [, seededNote, projectId] = /NOTE (\d+) (\d+)/.exec(printed) ?? [];
    const seededTitle = /TITLE Decision: (.+)/.exec(printed)?.[1].trim();
    if (!email || !seededNote) throw new Error(`Staging failed:\n${printed}`);

    await page.evaluate(() => localStorage.removeItem("isSigningIn"));
    await context.clearCookies();
    await page.goto(`${cfg.web}/signin?lang=en`);
    await page.getByPlaceholder("Enter your email").fill(email);
    await page.getByPlaceholder("Enter your password").fill(PASSWORD);
    await page.getByRole("button", { name: "Sign In", exact: true }).click();
    await page.waitForURL((u) => !/signin/.test(String(u)), { timeout: 90_000 });
    await page.waitForTimeout(5000);

    const app = await askToConnect(cfg.api, cfg.base + 9);
    await page.goto(app.address);
    const allow = page.getByRole("button", { name: "Allow", exact: true });
    await allow.waitFor();
    await page.waitForTimeout(1500);
    await allow.click();
    const password = page.getByRole("dialog").locator('input[type="password"]');
    await password.fill(PASSWORD);
    await page.getByRole("button", { name: "Continue" }).click();
    const token = await app.connected;

    let id = 0;
    /** One MCP tool call, as the connected app makes it. Returns the tool's answer. */
    const call = async (name, args = {}) => {
        const response = await fetch(`${cfg.api}/api/public/v1/mcp`, {
            method: "POST",
            headers: {
                authorization: `Bearer ${token}`,
                "content-type": "application/json",
                accept: "application/json, text/event-stream",
                // The server closes an idle connection; a reused one would fail.
                connection: "close",
            },
            body: JSON.stringify({
                jsonrpc: "2.0",
                id: ++id,
                method: "tools/call",
                params: { name, arguments: args },
            }),
        });
        const text = await response.text();
        const line = text.startsWith("{") ? text : /^data: (.*)$/m.exec(text)?.[1];
        const result = line && JSON.parse(line).result;
        if (!response.ok || !result || result.isError)
            throw new Error(`${name} failed (${response.status}): ${text.slice(0, 600)}`);
        return result.structuredContent ?? JSON.parse(result.content[0].text);
    };

    const project_id = Number(projectId);
    const listed = await call("list_tasks", { project_id, limit: 50 });
    const taskNamed = (words) => {
        const row = listed.tasks.find((t) => t.title.toLowerCase().includes(words));
        if (!row) throw new Error(`No task "${words}" in ${listed.tasks.map((t) => t.title)}`);
        return String(row.task_id);
    };
    const legal = taskNamed("legal");
    const announce = taskNamed("announcement");
    const script = taskNamed("script");
    const room = taskNamed("room");
    const today = new Intl.DateTimeFormat("sv-SE", { timeZone: ZONE }).format(new Date());

    // Decisions: the demo's own note, said who and why, and four more.
    await call("update_note", {
        note_id: seededNote,
        note_type: "task",
        // The demo's note starts its title in lower case.
        title: `Decision: ${seededTitle[0].toUpperCase()}${seededTitle.slice(1)}`,
        decision: {
            decided_by: "user",
            why: "The legal review ends a week before, and nothing is announced before sign-off.",
        },
    });
    const decisions = [
        [
            announce,
            "Email current customers before the public post",
            "They should hear it from us before anyone else does.",
        ],
        [
            script,
            "Show the demo from a recording, not live",
            "The meeting room Wi-Fi dropped twice last week.",
        ],
        [
            legal,
            "Keep the current sign-up form for the launch",
            "A new form needs another legal check, and there is no time for it.",
        ],
        [
            room,
            "Hold the demo in the large room",
            "Twenty people said yes, and the small room seats twelve.",
        ],
    ];
    const noteIds = [];
    for (const [task_id, title, why] of decisions) {
        const note = await call("create_note", {
            note_type: "task",
            project_id,
            task_id,
            title: `Decision: ${title}`,
            content_text: `## Decided\n\n${title}.\n\n## Why\n\n${why}`,
            decision: { decided_by: "user", why },
        });
        noteIds.push(Number(note.note_id));
    }
    // One choice the app made itself: counted under "AI decided".
    const own = await call("create_note", {
        note_type: "task",
        project_id,
        task_id: script,
        title: "Decision: Open the demo script with the sign-up",
        content_text: "## Decided\n\nThe first scene is the sign-up.",
        decision: { decided_by: "ai", why: "It is the first thing a new customer does." },
    });
    noteIds.push(Number(own.note_id));
    // Written on one day here; in a team they are spread over the weeks.
    django(`from datetime import timedelta
from django.utils import timezone
from origin.models.note.task_note_models import TaskNoteMaster
for note_id, days in zip([${[...noteIds, Number(seededNote)].join(", ")}], [0, 1, 3, 6, 2, 9]):
    TaskNoteMaster.objects.filter(note_id=note_id).update(ts_created_at=timezone.now() - timedelta(days=days))
`);

    // Planned for today.
    for (const [title, priority] of [
        ["Send the invite list for the demo", "High"],
        ["Check the wording on the pricing page", "Normal"],
    ])
        await call("create_task", {
            project_id,
            title,
            assignee_id: userId,
            due_date: today,
            priority,
        });
    // Everything above happened a while ago: otherwise each of those tasks reads "active now".
    django(`from datetime import timedelta
from django.db.models import F
from origin.models.common.agent_call_models import AgentCall
from origin.models.task.task_activity_models import TaskActivity
from origin.models.task.task_models import TaskMaster
back = timedelta(minutes=45)
tasks = TaskMaster.objects.filter(project_id=${project_id})
TaskActivity.objects.filter(task__in=tasks).update(ts_created_at=F("ts_created_at") - back)
tasks.update(last_progress_at=F("last_progress_at") - back)
AgentCall.objects.filter(user_id="${userId}").update(ts=F("ts") - back)
`);

    // Finished today.
    for (const [title, reason] of [
        ["Fix the broken link on the sign-up page", "Fixed the link and checked it on a phone."],
        ["Group the beta testers' questions", "Sorted the questions into four topics."],
    ]) {
        const made = await call("create_task", {
            project_id,
            title,
            assignee_id: userId,
            status: "WIP",
        });
        await call("update_task", { task_id: String(made.task_id), status: "Closed", reason });
    }
    // Active now.
    await call("update_task", {
        task_id: script,
        status: "WIP",
        reason: "Two of the three scenes are drafted. Writing the last one now.",
    });
    await call("add_comment", {
        task_id: room,
        body_text:
            "The large room is free that afternoon. I asked for it and will note the answer.",
    });
    // Needs you.
    await call("add_comment", {
        task_id: announce,
        body_text: "The draft is ready. One thing to settle before it goes out.",
        question: {
            text: "Should the announcement go out on launch day or the day before?",
            options: ["Launch day", "The day before"],
            recommendation: "Launch day, because legal sign-off comes first.",
            decider_id: userId,
        },
    });

    // The two views, without the side bars: a narrow window keeps the app's words readable.
    for (const [file, where, testid, width] of [
        ["agent-work.png", "/workspace/inbox/agents", "agent-work", 960],
        ["decisions.png", "/workspace/notes/decisions", "decisions-view", 1180],
    ]) {
        await page.setViewportSize({ width, height: 900 });
        await page.goto(cfg.web + where);
        const view = page.getByTestId(testid);
        await view.waitFor({ timeout: 90_000 });
        await page.waitForTimeout(6000);
        await page.mouse.move(2, 898);
        const { x } = await view.boundingBox();
        await shoot(file, { clip: { x, y: 0, width: width - x, height: 640 } });
        console.log(file, width - x, "css px wide");
    }
} catch (error) {
    await shoot("failed.png").catch(() => {});
    throw error;
} finally {
    await browser.close();
    web.close();
    web.closeAllConnections();
}
