import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join, dirname, resolve } from "node:path";
import { setTimeout as delay } from "node:timers/promises";

const browser = process.argv[2];
if (!browser) throw new Error("Pass the path to a Chromium browser executable.");
const temporaryRoot = resolve(tmpdir());
const profile = await mkdtemp(join(temporaryRoot, "tinyseasons-preview-"));
const child = spawn(browser, [
    "--headless", "--disable-gpu", "--no-first-run", "--remote-debugging-port=0",
    "--user-data-dir=" + profile, "about:blank"
], { stdio: "ignore", windowsHide: true });
let launchError;
child.on("error", error => { launchError = error; });

async function until(action) {
    for (let i = 0; i < 100; i++) {
        if (launchError) throw launchError;
        const value = await action();
        if (value) return value;
        await delay(100);
    }
    throw new Error("Timed out waiting for preview");
}

let socket;
try {
    const port = await until(async () => {
        try {
            return (await readFile(join(profile, "DevToolsActivePort"), "utf8")).split(/\r?\n/)[0];
        } catch (error) {
            if (error.code !== "ENOENT") throw error;
        }
    });
    const response = await fetch("http://127.0.0.1:" + port + "/json/list");
    const [page] = (await response.json()).filter(target => target.type === "page");
    socket = new WebSocket(page.webSocketDebuggerUrl);
    await new Promise((resolveOpen, rejectOpen) => {
        socket.addEventListener("open", resolveOpen, { once: true });
        socket.addEventListener("error", rejectOpen, { once: true });
    });
    const pending = new Map();
    const errors = [];
    let sequence = 0;
    socket.addEventListener("message", ({ data }) => {
        const message = JSON.parse(data);
        if (message.method === "Runtime.exceptionThrown") errors.push(message.params.exceptionDetails.text);
        if (message.id && pending.has(message.id)) {
            const { resolveCall, rejectCall } = pending.get(message.id);
            pending.delete(message.id);
            if (message.error) rejectCall(new Error(message.error.message));
            else resolveCall(message.result);
        }
    });
    function call(method, params = {}) {
        return new Promise((resolveCall, rejectCall) => {
            const id = ++sequence;
            pending.set(id, { resolveCall, rejectCall });
            socket.send(JSON.stringify({ id, method, params }));
        });
    }
    async function evaluate(expression) {
        const result = await call("Runtime.evaluate", { expression, returnByValue: true });
        if (result.exceptionDetails) throw new Error(result.exceptionDetails.exception?.description);
        return result.result.value;
    }
    await call("Runtime.enable");
    await call("Emulation.setEmulatedMedia", { features: [{ name: "prefers-reduced-motion", value: "reduce" }] });
    await call("Emulation.setDeviceMetricsOverride", { width: 1440, height: 1000, deviceScaleFactor: 1, mobile: false });
    await call("Page.navigate", { url: new URL("./index.html", import.meta.url).href });
    await until(() => evaluate('document.querySelector("canvas")?.dataset.ready === "true"'));
    assert.equal(await evaluate("Object.keys(sprites).length"), 22);
    assert.equal(await evaluate("paused"), true);
    assert.equal(await evaluate(`(() => {
        let draws = 0;
        const drawImage = context.drawImage;
        context.drawImage = function (...args) { draws++; return drawImage.apply(this, args); };
        try { render(0); return draws; } finally { context.drawImage = drawImage; }
    })()`), 19);
    assert.equal(await evaluate(`pause.click();
        for (const button of buttons) button.click();
        [...actors.keys()].sort().join(",")`), "penguins,presents,reindeer,santa,stars");
    assert.deepEqual(await evaluate(`(() => {
        const positions = [];
        const actor = actors.get("santa");
        const translate = context.translate;
        context.translate = function (x, y) { positions.push(x); translate.call(this, x, y); };
        try {
            const first = paintActor("santa", { ...actor, start: clock - 2 });
            const second = paintActor("santa", { ...actor, start: clock - 3 });
            const expired = paintActor("santa", { ...actor, start: clock - 100 });
            return [first, second, expired, positions.length, positions[34] > positions[15]];
        } finally { context.translate = translate; }
    })()`), [true, true, false, 38, true]);
    assert.equal(await evaluate(`document.getElementById("santa").click(); actors.has("santa")`), false);
    assert.equal(await evaluate(`intensity.value = "80"; intensity.dispatchEvent(new Event("input"));
        document.getElementById("amount").value`), "80%");
    assert.equal(await evaluate(`document.getElementById("show-window").click(); document.getElementById("mock").hidden`), false);
    assert.equal(await evaluate(`appearance.click(); document.documentElement.classList.contains("light")`), true);
    assert.equal(await evaluate(`wallpaper.value = "checker"; updateDesktop(); asset.value = "tree"; rerender();
        getComputedStyle(document.querySelector(".dock")).display`), "none");
    assert.equal(await evaluate(`document.getElementById("present").click();
        desktop.classList.contains("presenting") && !leave.hidden`), true);
    await evaluate("endPresentation()");
    assert.equal(await evaluate("desktop.classList.contains('presenting')"), false);
    assert.equal(await evaluate(`quality.value = "low"; quality.dispatchEvent(new Event("change")); quality.value`), "low");

    assert.equal(await evaluate(`menuButton.click(); !panel.hidden && menuButton.ariaExpanded === "true"`), true);
    assert.equal(await evaluate(`panel.querySelector('[data-feature="accumulation"]').click();
        document.getElementById("accumulation").checked`), true);
    assert.equal(await evaluate(`const snow = panel.querySelector('[data-pref="snow"]');
        snow.value = "40"; snow.dispatchEvent(new Event("input", { bubbles: true }));
        intensity.value`), "40");
    assert.equal(await evaluate(`panel.querySelector('[data-feature-button="snowmen"]').click();
        !document.getElementById("snowmen").checked`), true);
    await evaluate(`panel.querySelector('[data-feature-button="snowmen"]').click()`);
    assert.equal(await evaluate(`panel.querySelector('[data-open="gallery"]').click();
        document.getElementById("gallery-dialog").open && document.querySelectorAll(".theme-card").length === 9 &&
        getComputedStyle(document.querySelector(".theme-card .christmas-art")).backgroundImage.includes("tree.png") &&
        [...document.querySelectorAll(".theme-card small")].filter(node => node.textContent.startsWith("Coming Soon")).length === 8`), true);
    await evaluate(`document.getElementById("gallery-dialog").close(); menuButton.click();
        panel.querySelector('[data-open="settings"]').click()`);
    assert.equal(await evaluate(`document.getElementById("settings-dialog").open &&
        settingsContent.textContent.includes("Coming Soon")`), true);
    assert.equal(await evaluate(`showPage("Appearance");
        const picker = settingsContent.querySelector('[data-pref="appearance"]');
        picker.value = "dark";
        picker.dispatchEvent(new Event("input", { bubbles: true }));
        !document.documentElement.classList.contains("light")`), true);
    assert.equal(await evaluate(`showPage("Performance");
        const fps = settingsContent.querySelector('[data-pref="fps"]');
        fps.value = "24";
        fps.dispatchEvent(new Event("input", { bubbles: true }));
        ui.fps`), 24);
    await evaluate(`document.getElementById("settings-dialog").close(); menuButton.click();
        pauseChoice.value = "900"; pauseChoice.dispatchEvent(new Event("change"))`);
    assert.equal(await evaluate("suspended()"), true);
    await evaluate(`pauseChoice.value = "0"; pauseChoice.dispatchEvent(new Event("change")); showMenu(false)`);
    assert.equal(await evaluate("suspended()"), false);
    assert.equal(await evaluate(`document.querySelector('[data-open="welcome"]').click();
        document.getElementById("welcome-next").click();
        !document.getElementById("welcome-preferences").hidden`), true);
    assert.equal(await evaluate(`document.getElementById("welcome-next").click();
        document.getElementById("welcome-dialog").open`), false);

    assert.equal(await evaluate(`wallpaper.value = "cinematic"; updateDesktop();
        sceneLook.value = "soft"; rerender();
        const cinemaState = desktop.dataset.wallpaper + ":" + snowBrightness[sceneLook.value];
        sceneLook.value = "vivid"; wallpaper.value = "bright"; updateDesktop(); cinemaState`), "cinematic:0.72");

    assert.deepEqual(await evaluate(`(() => {
        if (paused) pause.click();
        cancelAnimationFrame(animationFrame);
        const click = name => {
            const item = targets.get(name);
            const box = canvas.getBoundingClientRect();
            canvas.dispatchEvent(new MouseEvent("click", { clientX: box.left + item.x, clientY: box.top + item.y }));
        };
        clock = 10;
        actors.clear();
        render(0);
        click("snowman");
        const collapsed = collapseTime === 10;
        clock = 11;
        render(0);
        const stayedCollapsed = !targets.has("snowman");
        clock = 14;
        actors.set("penguins", {start: 10, direction: 1});
        render(0);
        click("penguin");
        const penguinJump = actors.get("penguins").reaction === 14;
        actors.set("presents", {start: 10.8, anchor: 0.57});
        render(0);
        click("present");
        const unwrapped = !actors.has("presents") && !giftMessage.hidden && giftIdeas.includes(giftMessage.textContent);
        click("tree-left");
        const treeLit = treeWaves.get("tree-left") === 14;
        document.getElementById("santa").checked = true;
        actors.set("santa", {start: 10.5, direction: 1});
        render(0);
        const random = Math.random;
        Math.random = () => 0.1;
        try { click("santa"); } finally { Math.random = random; }
        const waved = actors.get("santa").wave === 14;
        const bonus = actors.get("presents").origin > 0;
        return [collapsed, stayedCollapsed, targets.has("snowman"), penguinJump, unwrapped, treeLit, waved, bonus];
    })()`), [true, true, true, true, true, true, true, true]);

    assert.deepEqual(await evaluate(`(() => {
        const tested = [];
        const original = paintSeason;
        paintSeason = (ctx, name, ...args) => {
            tested.push(name + ":" + seasonalScenes[name].effect);
            original(ctx, name, ...args);
        };
        try {
            for (const name of ["winter", "spring", "summer", "autumn"]) {
                seasonPreview.value = name;
                seasonPreview.dispatchEvent(new Event("change"));
                if (!wallpaper.disabled || !buttons.every(button => button.hidden)) throw new Error("Season controls");
                if (!targets.has("season-friend") || !seasonArt[name + "-tree"].naturalWidth ||
                    !seasonArt[name + "-detail"].naturalWidth) throw new Error("Season artwork");
                if (paused) pause.click();
                cancelAnimationFrame(animationFrame);
                const friend = targets.get("season-friend");
                const box = canvas.getBoundingClientRect();
                canvas.dispatchEvent(new MouseEvent("click", { clientX: box.left + friend.x, clientY: box.top + friend.y }));
                if (seasonReactions.get(name) !== clock) throw new Error("Season mascot reaction");
            }
        } finally {
            paintSeason = original;
            seasonPreview.value = "christmas";
            seasonPreview.dispatchEvent(new Event("change"));
        }
        return [...new Set(tested)];
    })()`), ["winter:snow", "spring:petal", "summer:firefly", "autumn:leaf"]);
    assert.equal(await evaluate(`document.getElementById("gallery-dialog").showModal();
        document.querySelector('[data-season-id="winter"] .season-card-action').click();
        const picked = seasonPreview.value;
        seasonPreview.value = "christmas";
        seasonPreview.dispatchEvent(new Event("change")); picked`), "winter");

    assert.equal(await evaluate(`(() => {
        for (const season of ["winter", "spring", "summer"]) {
            const frames = new Set();
            for (let i = 0; i < 120; i++) frames.add(wildlifePose(season, width, height, i / 30, Infinity).art);
            if (!Array.from({ length: 4 }, (_, n) => season + "-motion-" + n).every(frame => frames.has(frame))) return false;
        }
        const grounded = wildlifePose("autumn", width, height, 0, Infinity);
        const ascending = wildlifePose("autumn", width, height, 0.42, 0.42);
        const descending = wildlifePose("autumn", width, height, 2.7, 2.7);
        const landed = wildlifePose("autumn", width, height, 4, 4);
        return grounded.art === "autumn-friend" && ascending.y < grounded.y &&
            ascending.art !== descending.art && landed.art === "autumn-friend" &&
            Object.values(rootedTrees).every(tree => tree.width > 0);
    })()`), true);

    assert.deepEqual(await evaluate(`(() => {
        seasonPreview.value = "spring";
        seasonPreview.dispatchEvent(new Event("change"));
        showPage("Appearance");
        const seasonal = document.getElementById("active-preview-name").textContent === "Spring Blossom" &&
            panel.querySelector(".theme-art img").src.endsWith("spring-friend.png") &&
            document.getElementById("quick-characters").hidden &&
            document.getElementById("quick-accumulation").hidden &&
            settingsContent.textContent.includes("Blossom rabbit") &&
            !settingsContent.textContent.includes("Snow accumulation") &&
            document.querySelector('[data-season-id="spring"]').classList.contains("active-theme-card");
        const quick = panel.querySelector('[data-feature="season-mascot"]');
        quick.click();
        const mirrored = !document.getElementById("season-mascot").checked &&
            !settingsContent.querySelector('[data-feature="season-mascot"]').checked &&
            !targets.has("season-friend");
        quick.click();
        seasonPreview.value = "christmas";
        seasonPreview.dispatchEvent(new Event("change"));
        const christmas = document.getElementById("active-preview-name").textContent === "Christmas Wonderland" &&
            !document.getElementById("quick-characters").hidden &&
            settingsContent.textContent.includes("Snow accumulation");
        return [seasonal, mirrored, christmas];
    })()`), [true, true, true]);

    assert.deepEqual(await evaluate(`(() => {
        const a = santaFlight(0.25, 1200, 75);
        const b = santaFlight(0.5, 1200, 75);
        const c = santaFlight(0.75, 1200, 75);
        return [a.pitch > 0, Math.abs(b.lift - 75) < 0.001, c.pitch < 0,
            a.progress < b.progress && b.progress < c.progress];
    })()`), [true, true, true, true]);

    assert.deepEqual(await evaluate(`["penguin", "reindeer"].map(name =>
        [stride(name, 0), stride(name, 0.16), stride(name, 0.46)].map(frame => sprites[frame].naturalHeight))`),
        [[199, 199, 199], [182, 182, 182]]);

    const screenshots = process.argv[3];
    if (screenshots) {
        await evaluate(`paused = true; updatePlayback(); clock = 8.2; quality.value = "full"; collapseTime = -Infinity;
            actors.clear();
            actors.set("santa", { start: clock - 5, direction: 1 });
            actors.set("penguins", { start: clock - 10, direction: 1 });
            actors.set("reindeer", { start: clock - 6.4, direction: -1 });
            document.getElementById("santa").checked = true;
            document.getElementById("accumulation").checked = true; settled = 0.76;
            intensity.value = "55"; intensity.dispatchEvent(new Event("input"));`);
        for (const mode of ["bright", "dark", "neutral", "checker", "cinematic"]) {
            await evaluate(`wallpaper.value = "${mode}"; asset.value = "tree";
                if (document.documentElement.classList.contains("light") !== ("${mode}" !== "dark")) appearance.click();
                document.getElementById("show-window").checked = "${mode}" === "bright";
                updateDesktop();`);
            if (mode === "cinematic") await evaluate('actors.get("santa").start = clock - 6.65; rerender()');
            const image = await call("Page.captureScreenshot", { format: "png", fromSurface: true });
            await writeFile(join(screenshots, "tinyseasons-" + mode + ".png"), Buffer.from(image.data, "base64"));
        }
        await evaluate(`wallpaper.value = "bright"; updateDesktop(); document.documentElement.classList.add("light")`);
        for (const season of ["winter", "spring", "summer", "autumn"]) {
            await evaluate(`seasonPreview.value = "${season}";
                seasonPreview.dispatchEvent(new Event("change"));`);
            const image = await call("Page.captureScreenshot", { format: "png", fromSurface: true });
            await writeFile(join(screenshots, "tinyseasons-season-" + season + ".png"), Buffer.from(image.data, "base64"));
        }
        await evaluate(`seasonPreview.value = "christmas"; seasonPreview.dispatchEvent(new Event("change"))`);
        const surfaces = {
            popover: "showMenu(true)",
            gallery: "showMenu(false); document.getElementById('gallery-dialog').showModal()",
            settings: "document.getElementById('gallery-dialog').close(); showPage('Appearance'); document.getElementById('settings-dialog').showModal()",
            onboarding: "document.getElementById('settings-dialog').close(); setWelcomeStep(0); document.getElementById('welcome-dialog').showModal()"
        };
        for (const [name, action] of Object.entries(surfaces)) {
            await evaluate(action);
            const image = await call("Page.captureScreenshot", { format: "png", fromSurface: true });
            await writeFile(join(screenshots, "tinyseasons-phase3-" + name + ".png"), Buffer.from(image.data, "base64"));
        }
    }
    assert.deepEqual(errors, []);
    console.log("Preview smoke test passed: 22 textures and interactive tree, Santa, snowman, penguin and presents, animation, desktop modes, presentation, four standalone seasons, reduced motion, popover, settings, gallery, pause and onboarding.");
} finally {
    socket?.close();
    if (child.pid && child.exitCode === null) {
        child.kill();
        await Promise.race([new Promise(done => child.once("exit", done)), delay(2000)]);
    }
    if (dirname(resolve(profile)) === temporaryRoot) {
        await rm(profile, { recursive: true, force: true, maxRetries: 4, retryDelay: 250 });
    }
}
