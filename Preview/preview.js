"use strict";

const canvas = document.getElementById("scene");
const context = canvas.getContext("2d");
const desktop = document.getElementById("desktop");
const wallpaper = document.getElementById("wallpaper");
const seasonPreview = document.getElementById("season-preview");
const sceneLook = document.getElementById("scene-look");
const snowBrightness = { soft: 0.72, balanced: 1, vivid: 1.3 };
const cinematic = () => wallpaper.value === "cinematic";
const crystal = new Path2D();
for (let arm = 0; arm < 6; arm++) {
    const angle = arm * Math.PI / 3;
    crystal.moveTo(0, 0);
    crystal.lineTo(Math.cos(angle) * 12, Math.sin(angle) * 12);
    for (const side of [-1, 1]) {
        crystal.moveTo(Math.cos(angle) * 8, Math.sin(angle) * 8);
        crystal.lineTo(Math.cos(angle) * 8 + Math.cos(angle + side * 1.9) * 4,
            Math.sin(angle) * 8 + Math.sin(angle + side * 1.9) * 4);
    }
}
const asset = document.getElementById("asset");
const quality = document.getElementById("quality");
const appearance = document.getElementById("appearance");
const leave = document.getElementById("leave");
const controls = document.getElementById("features");
const intensity = document.getElementById("intensity");
const pace = document.getElementById("pace");
const pause = document.getElementById("pause");
const motion = matchMedia("(prefers-reduced-motion: reduce)");
const sprites = {};
const flakeLayers = [
    { count: 102, speed: 30, radius: 1, opacity: 0.38 },
    { count: 65, speed: 48, radius: 1.7, opacity: 0.58 },
    { count: 34, speed: 76, radius: 2.5, opacity: 0.83 }
];
const actors = new Map();
const targets = new Map();
const treeWaves = new Map();
const giftIdeas = ["Make cinnamon cocoa", "Leave a kind note", "Build a winter playlist",
    "Send someone a photo", "Fold a paper snowflake", "Take a twinkle-light walk"];
const giftMessage = document.getElementById("gift-message");
let collapseTime = -Infinity;
let giftTimeout;

function target(name, x, y, w, h) {
    const scale = /^(santa|snowman|penguin)$/.test(name) ? (preferences()?.size ?? 100) / 100 : 1;
    targets.set(name, { x, y, w: w * scale, h: h * scale });
}

function hitTarget(event) {
    const box = canvas.getBoundingClientRect();
    const x = event.clientX - box.left;
    const y = event.clientY - box.top;
    return [...targets].reverse().find(([, box]) =>
        Math.abs(x - box.x) <= box.w / 2 && Math.abs(y - box.y) <= box.h / 2)?.[0];
}

canvas.addEventListener("pointermove", event => {
    canvas.style.cursor = !paused && hitTarget(event) ? "pointer" : "";
});
canvas.addEventListener("pointerleave", () => { canvas.style.cursor = ""; });
canvas.addEventListener("click", event => {
    if (paused || suspended()) return;
    const hit = hitTarget(event);
    if (hit === "snowman" && clock - collapseTime > 3.8) {
        collapseTime = clock;
    } else if (hit === "penguin") {
        const actor = actors.get("penguins");
        if (actor && (actor.reaction == null || clock - actor.reaction > 0.62)) actor.reaction = clock;
    } else if (hit === "season-friend") {
        reactSeasonFriend();
    } else if (hit?.startsWith("tree-")) {
        if (clock - (treeWaves.get(hit) ?? -Infinity) >= 2) treeWaves.set(hit, clock);
    } else if (hit === "santa") {
        const santa = actors.get("santa");
        if (santa && clock - (santa.wave ?? -Infinity) >= 0.88) {
            santa.wave = clock;
            if (enabled("presents") && !actors.has("presents") && Math.random() < 0.35) {
                const sleigh = targets.get("santa");
                actors.set("presents", { start: clock,
                    anchor: Math.min(0.96, Math.max(0.04, sleigh.x / width)), origin: sleigh.y + 12 });
            }
        }
    } else if (hit === "present") {
        actors.delete("presents");
        giftMessage.textContent = giftIdeas[Math.floor(Math.random() * giftIdeas.length)];
        giftMessage.hidden = false;
        clearTimeout(giftTimeout);
        giftTimeout = setTimeout(() => { giftMessage.hidden = true; }, 3800);
    }
    rerender();
});
const deadlines = new Map();
const interval = { santa: 19, penguins: 9, reindeer: 13, stars: 12, presents: 17 };
const buttons = [...document.querySelectorAll("[data-play]")];
let width = 880;
let height = 550;
let clock = 0;
let previous;
let paused = motion.matches;
let settled = 0;
let animationFrame;
let ready = false;

const enabled = feature => document.getElementById(feature).checked;
const between = (min, max) => min + Math.random() * (max - min);
const preferences = () => window.previewPreferences;
const suspended = () => preferences() && (!preferences().enabled || preferences().pauseUntil > Date.now());
const activity = () => (preferences()?.activity ?? 100) / 100;
const number = () => Number(intensity.value) / 100 * activity();
const flakes = flakeLayers.map(layer => Array.from({ length: layer.count * 2 }, () => ({
    x: Math.random(), y: Math.random(), speed: between(0.7, 1.3), phase: between(0, Math.PI * 2)
})));

function drawSprite(name, x, y, scale = 1, angle = 0, direction = 1) {
    const image = sprites[name];
    if (/^(snowman|penguin|reindeer|sleigh)/.test(name)) scale *= (preferences()?.size ?? 100) / 100;
    const w = image.naturalWidth * scale / 2;
    const h = image.naturalHeight * scale / 2;
    context.save();
    context.translate(x, y);
    context.rotate(angle);
    context.scale(direction, 1);
    context.drawImage(image, -w / 2, -h / 2, w, h);
    context.restore();
}

function drawSnow(first, last, dt) {
    if (!enabled("snowfall")) return;
    context.fillStyle = "#edf8ff";
    for (let depth = first; depth < last; depth++) {
        const layer = flakeLayers[depth];
        const count = Math.round(layer.count * number() * (cinematic() ? 2 : 1) * (quality.value === "low" ? 0.5 : 1));
        for (let index = 0; index < count; index++) {
            const flake = flakes[depth][index];
            flake.y = (flake.y + dt * layer.speed * flake.speed / height) % 1;
            const wind = (Math.sin(clock * 0.7 + flake.phase) * 13 + Math.sin(clock * 0.22) * 8 + 7) * (depth + 1);
            flake.x = (flake.x + dt * wind / width + 1) % 1;
        }

        context.globalAlpha = Math.min(1, layer.opacity * snowBrightness[sceneLook.value]);
        context.beginPath();
        for (let index = 0; index < count; index++) {
            const flake = flakes[depth][index];
            const x = flake.x * width;
            const y = flake.y * height;
            const radius = layer.radius * flake.speed;
            context.moveTo(x + radius, y);
            context.arc(x, y, radius, 0, Math.PI * 2);
        }
        context.fill();
        if (depth === 2 && sceneLook.value === "vivid") {
            context.strokeStyle = "#f6fcff";
            context.lineWidth = 1.2;
            for (let index = 0; index < count; index += cinematic() ? 2 : 5) {
                const flake = flakes[depth][index];
                context.save();
                context.translate(flake.x * width, flake.y * height);
                context.rotate(clock * 0.21 + flake.phase);
                const scale = (cinematic() ? 0.96 : 0.63) * flake.speed;
                context.scale(scale, scale);
                context.stroke(crystal);
                context.restore();
            }
        }
    }
    context.globalAlpha = 1;
}

function tree(x, scale, key) {
    const y = height - 8 - 82.5 * scale;
    drawSprite("tree", x, y, scale);
    target(key, x, y, 132 * scale, 165 * scale);
    const elapsed = clock - (treeWaves.get(key) ?? -Infinity);
    if (elapsed < 2) {
        for (let i = 0; i < 7; i++) {
            const phase = elapsed - i * 0.17;
            if (phase < 0 || phase > 0.78) continue;
            const side = i % 2 ? 1 : -1;
            const xOffset = side * (31 - i * 4) * scale;
            const yOffset = (48 - i * 17) * scale;
            context.globalAlpha = Math.sin(phase / 0.78 * Math.PI);
            drawSprite("glow", x + xOffset, y + yOffset, scale * (i === 6 ? 2.3 : 1.3));
            if (i < 5) {
                context.fillStyle = "#fff";
                context.beginPath();
                context.arc(x + xOffset + side * phase * 22, y + yOffset + phase * 40, 2 * scale, 0, Math.PI * 2);
                context.fill();
            }
        }
        context.globalAlpha = 1;
    }
    if (!enabled("lights")) return;
    const points = [[-4, -37.5], [9, -18.5], [-17, -1.5], [17, 6.5],
        [-30, 23.5], [-1, 32.5], [30, 40.5], [-20, 50.5]];
    context.fillStyle = "#ffe5ac";
    for (const [index, [dx, dy]] of points.entries()) {
        context.globalAlpha = Math.pow((1 + Math.sin(clock * 2.1 + index * 2.35)) / 2, 3);
        drawSprite("glow", x + dx * scale, y + dy * scale, scale);
    }
    context.globalAlpha = 1;
}

function play(feature) {
    if (seasonPreview.value !== "christmas" || !ready || paused || suspended() || !enabled(feature)) return;
    const direction = feature === "santa" || Math.random() > 0.5 ? 1 : -1;
    actors.set(feature, { start: clock, direction, anchor: between(0.34, 0.69) });
}

function stride(name, elapsed) {
    const step = name === "penguin" ? 0.14 : 0.115;
    const strideDuration = step * 4 * 7;
    const phase = elapsed % (strideDuration + 0.13);
    if (phase >= strideDuration) return name === "penguin" ? name : name + "-blink";
    return [name, name + "-step-1", name, name + "-step-2"][Math.floor(phase / step) % 4];
}

function santaFlight(fraction, distance, climb) {
    const t = Math.max(0, Math.min(1, fraction));
    const turn = 2 * Math.PI * t;
    return {
        progress: t - 0.055 * Math.sin(turn),
        lift: climb * Math.sin(Math.PI * t) ** 2,
        pitch: Math.atan2(climb * Math.PI * Math.sin(turn),
            Math.max(1, distance) * (1 - 0.11 * Math.PI * Math.cos(turn)))
    };
}

function paintActor(feature, actor) {
    const elapsed = clock - actor.start;
    if (feature === "stars" || feature === "presents") {
        const duration = feature === "stars" ? 1.45 : 6;
        if (elapsed >= duration) return false;
        if (feature === "stars") {
            context.globalAlpha = Math.min(1, elapsed * 5, (duration - elapsed) * 2);
            drawSprite("star", width * (actor.anchor + elapsed * 0.24), height * (0.12 + elapsed * 0.17), 0.72, 0.2);
        } else {
            const fall = Math.min(1, elapsed / 2.4);
            const ground = height - 24;
            const bounce = elapsed > 2.4 && elapsed < 2.8 ? Math.sin((elapsed - 2.4) / 0.4 * Math.PI) * 13 : 0;
            context.globalAlpha = Math.min(1, (duration - elapsed) * 2);
            const x = width * actor.anchor;
            const origin = actor.origin ?? -20;
            const y = origin + (ground - origin) * fall ** 2 - bounce;
            drawSprite("present", x, y, 0.8, fall * Math.PI * 2);
            if (fall === 1 && elapsed < 5.6) target("present", x, y, 49, 49);
        }
    } else {
        const santa = feature === "santa";
        const heroScale = santa && cinematic() ? Math.min(2.5, Math.max(1.2, width / 495)) : 1;
        const margin = santa ? 310 * heroScale : 55;
        const speed = santa ? 155 : feature === "penguins" ? 34 : 56;
        const fraction = elapsed * speed / (width + margin * 2);
        if (fraction >= 1) return false;
        const distance = width + margin * 2;
        const flight = santa ? santaFlight(fraction, distance, Math.min(75, height * 0.10)) : null;
        const progress = flight?.progress ?? fraction;
        const x = actor.direction === 1 ? -margin + progress * distance :
            width + margin - progress * distance;
        context.globalAlpha = Math.min(1, fraction * 12, (1 - fraction) * 12);
        if (santa) {
            const y = height * 0.36 - flight.lift + Math.sin(elapsed * 2.4) * 2.8;
            const fade = context.globalAlpha;
            context.save();
            const rise = Math.sin(-flight.pitch) * heroScale;
            const run = Math.cos(flight.pitch) * heroScale;
            context.transform(run, rise, -rise, run, x - run * x + rise * y, y - rise * x - run * y);
            const waveAge = clock - (actor.wave ?? -Infinity);
            const waving = waveAge < 0.88;
            const sparkCount = quality.value === "low" ? 6 : 15;
            for (let i = 0; i < sparkCount; i++) {
                const age = (elapsed * 1.1 + i / sparkCount) % 1;
                context.globalAlpha = fade * (1 - age) * 0.73;
                drawSprite(waving && i % 2 ? "crimson-glow" : "glow", x - 44 - age * 95, y + 12 + Math.sin(i * 4.7) * age * 22, 0.38 + age * 0.12);
            }
            context.globalAlpha = fade;
            drawSprite(waving && (waveAge < 0.32 || waveAge >= 0.44) ? "sleigh-wave" : "sleigh", x, y, 0.91);
            if (fade > 0.45) target("santa", x, y, 124 * heroScale, 94 * heroScale);
            const herd = [];
            for (let i = 0; i < 3; i++) {
                const lift = waving ? Math.sin(Math.min(1, Math.max(0, (waveAge - i * 0.07) / 0.55)) * Math.PI) * 11 : 0;
                const phase = elapsed * 9.52 - i * 0.81;
                const frame = ((Math.floor(phase) % 4) + 4) % 4;
                herd.push({ x: x + 106 + i * 68, y: y - 7 - i * 6 + Math.sin(phase * Math.PI / 2) * 2.3 - lift, frame });
            }
            context.strokeStyle = "#c28355";
            context.lineWidth = 1.35;
            context.beginPath();
            let previous = { x: x + 38, y: y - 2 };
            for (const deer of herd) {
                const collar = { x: deer.x + 16, y: deer.y - 4 };
                context.moveTo(previous.x, previous.y);
                context.quadraticCurveTo((previous.x + collar.x) / 2, Math.max(previous.y, collar.y) + 9, collar.x, collar.y);
                previous = collar;
            }
            context.stroke();
            for (const deer of herd) drawSprite("reindeer-flight-" + deer.frame, deer.x, deer.y, 0.64);
            context.restore();
        } else {
            const penguin = feature === "penguins";
            const reaction = clock - (actor.reaction ?? -Infinity);
            const surprised = penguin && reaction < 0.62;
            const jump = surprised ? Math.sin(reaction / 0.62 * Math.PI) * 28 : 0;
            const sprite = surprised ? "penguin-surprised" : stride(penguin ? "penguin" : "reindeer", elapsed);
            const scale = penguin ? 0.53 : 0.61;
            const sizeScale = scale * ((preferences()?.size ?? 100) / 100);
            const foot = height - (penguin ? 14 : 18);
            const spriteHeight = sprites[sprite].naturalHeight * sizeScale / 2;
            const y = foot - spriteHeight / 2 - jump;
            const alpha = context.globalAlpha;
            seasonShadow(context, x, foot, sprites[sprite].naturalWidth * sizeScale * 0.39,
                alpha * Math.max(0.05, 0.27 - jump / 148));
            drawSprite(sprite, x, y, scale, 0, actor.direction);
            if (penguin && alpha > 0.5) target("penguin", x, y, 48, 58);
        }
    }
    context.globalAlpha = 1;
    return true;
}

function render(dt) {
    targets.clear();
    context.clearRect(0, 0, width, height);
    if (seasonPreview.value !== "christmas") {
        paintSeason(context, seasonPreview.value, width, height, clock,
                        suspended() || !enabled("season-effects") ? 0 : number(), quality.value === "low",
            enabled("season-foliage"), enabled("season-mascot") && !suspended());
        return;
    }
    if (wallpaper.value === "checker" && asset.value) {
        const image = sprites[asset.value];
        const scale = Math.min(width * 0.58 / (image.naturalWidth / 2), height * 0.73 / (image.naturalHeight / 2), 3.0);
        drawSprite(asset.value, width / 2, height / 2, scale);
        return;
    }
    if (suspended()) return;
    drawSnow(0, 1, dt);
    if (enabled("accumulation")) {
        settled = Math.max(0, Math.min(1, settled + dt * (enabled("snowfall") ? number() / 15 : -0.08)));
        const powder = context.createLinearGradient(0, height - 24, 0, height);
        powder.addColorStop(0, "#faffff55");
        powder.addColorStop(0.59, "#f2faffeb");
        powder.addColorStop(1, "#b1c6e3cc");
        context.fillStyle = powder;
        context.beginPath();
        context.moveTo(0, height - settled * 14);
        context.quadraticCurveTo(width * 0.24, height - settled * 30, width * 0.54, height - settled * 7);
        context.quadraticCurveTo(width * 0.79, height - settled * 22, width, height - settled * 13);
        context.lineTo(width, height);
        context.lineTo(0, height);
        context.fill();
    }
    if (enabled("trees")) {
        tree(width * 0.14, cinematic() ? 1.16 : 0.71, "tree-left");
        tree(width * 0.85, cinematic() ? 1.55 : 0.89, "tree-right");
    }
    if (enabled("snowmen")) {
        const blink = clock % 4.9 > 4.76;
        const hop = Math.max(0, 1 - Math.abs(clock % 9 - 7.2) * 3) * 7;
        const x = width * 0.29;
        const y = height - 45;
        const time = clock - collapseTime;
        const reform = Math.max(0, Math.min(1, (time - 3.35) / 0.42));
        const fall = Math.min(1, time / 0.26);
        const snow = (1 - fall) + reform;
        if (snow < 1) {
            context.globalAlpha = 1 - snow;
            drawSprite("snowman-pile", x, y, 0.69);
        }
        if (snow > 0) {
            context.globalAlpha = snow;
            drawSprite(blink ? "snowman-blink" : "snowman", x, y - hop * snow + (1 - snow) * 12, 0.69,
                Math.sin(clock * 1.2) * 0.047);
        }
        context.globalAlpha = 1;
        if (time > 3.8) target("snowman", x, y, 72, 80);
    }
    for (const [feature, actor] of actors) {
        if (!enabled(feature) || !paintActor(feature, actor)) actors.delete(feature);
    }
    drawSnow(1, 3, dt);
}

function frame(timestamp) {
    if (paused || suspended() || document.hidden) { previous = undefined; return; }
    const limit = Math.min(preferences()?.fps ?? 60, quality.value === "low" ? 30 : 60);
    if (previous !== undefined && timestamp - previous < 1000 / limit - 1.1) {
        animationFrame = requestAnimationFrame(frame);
        return;
    }
    const dt = previous === undefined ? 0 : Math.min(0.06, (timestamp - previous) / 1000) * (preferences()?.speed ?? 100) / 100;
    previous = timestamp;
    clock += dt;
    for (const [feature, seconds] of Object.entries(interval)) {
        if (clock >= deadlines.get(feature)) {
            if (activity() > 0 && !actors.has(feature)) play(feature);
            deadlines.set(feature, clock + seconds * Number(pace.value) * between(0.65, 1.35) / Math.max(0.2, activity()));
        }
    }
    render(dt);
    animationFrame = requestAnimationFrame(frame);
}

function rerender() {
    if (ready) render(0);
}

function updatePlayback() {
    cancelAnimationFrame(animationFrame);
    previous = undefined;
    pause.textContent = paused ? "Play" : "Pause";
    document.getElementById("season-action").disabled = paused || suspended() || !enabled("season-mascot");
    pause.setAttribute("aria-pressed", String(paused));
    for (const button of buttons) button.disabled = seasonPreview.value !== "christmas" || paused || suspended() || !enabled(button.dataset.play);
    if (ready && !paused && !suspended() && !document.hidden) animationFrame = requestAnimationFrame(frame);
    else rerender();
}

function resize() {
    const box = canvas.getBoundingClientRect();
    const ratio = Math.min(2, devicePixelRatio || 1);
    width = Math.max(1, box.width);
    height = Math.max(1, box.height);
    canvas.width = Math.round(width * ratio);
    canvas.height = Math.round(height * ratio);
    context.setTransform(ratio, 0, 0, ratio, 0, 0);
    rerender();
}

function updateDesktop() {
    const checker = wallpaper.value === "checker";
    desktop.dataset.wallpaper = wallpaper.value;
    document.getElementById("inspector").hidden = !checker;
    document.getElementById("window-control").hidden = checker;
    document.getElementById("mock").hidden = !document.getElementById("show-window").checked;
    rerender();
}

appearance.addEventListener("click", () => {
    const light = document.documentElement.classList.toggle("light");
    appearance.textContent = light ? "Dark appearance" : "Light appearance";
    appearance.setAttribute("aria-pressed", String(light));
});
seasonPreview.addEventListener("change", () => {
    const christmas = seasonPreview.value === "christmas";
    desktop.dataset.season = seasonPreview.value;
    desktop.style.cursor = "";
    canvas.style.cursor = "";
    canvas.setAttribute("aria-label", christmas ? "Interactive Christmas Wonderland scene" :
        seasonPreview.selectedOptions[0].textContent + " animated seasonal preview");
    wallpaper.disabled = !christmas;
    wallpaper.closest("label").hidden = !christmas;
    document.getElementById("features").hidden = !christmas;
    document.getElementById("season-elements").hidden = christmas;
    document.getElementById("event-pace-control").hidden = !christmas;
    document.getElementById("preview-title").textContent = christmas ? "Christmas Wonderland" :
        ({winter: "Winter Moonlight", spring: "Spring Blossom", summer: "Summer Pond", autumn: "Autumn Harvest"})[seasonPreview.value];
    for (const button of buttons) button.hidden = !christmas;
    seasonAction.hidden = christmas;
    if (!christmas) seasonAction.textContent = seasonPreview.value === "autumn" ? "Watch owl fly" :
        "Greet " + seasonNames[seasonPreview.value];
    document.getElementById("features").disabled = !christmas;
    document.getElementById("inspector").hidden = !christmas || wallpaper.value !== "checker";
    document.querySelector('label[for="intensity"]').firstChild.textContent =
        christmas ? "Snowfall intensity " : "Effect intensity ";
    if (!christmas) {
        actors.clear();
        giftMessage.hidden = true;
    }
    updatePlayback();
    rerender();
});
wallpaper.addEventListener("change", () => {
    updateDesktop();
    if (cinematic()) play("santa");
});
sceneLook.addEventListener("change", rerender);
asset.addEventListener("change", rerender);
quality.addEventListener("change", rerender);
document.getElementById("show-window").addEventListener("change", updateDesktop);
function endPresentation() {
    desktop.classList.remove("presenting");
    leave.hidden = true;
    if (document.fullscreenElement === desktop) document.exitFullscreen().catch(() => {});
}
document.getElementById("present").addEventListener("click", () => {
    desktop.classList.add("presenting");
    leave.hidden = false;
    desktop.requestFullscreen?.().catch(() => {});
});
leave.addEventListener("click", endPresentation);
document.addEventListener("fullscreenchange", () => {
    if (!document.fullscreenElement) endPresentation();
});
document.addEventListener("keydown", event => {
    if (event.key === "Escape" && desktop.classList.contains("presenting")) endPresentation();
});
pause.addEventListener("click", () => { paused = !paused; updatePlayback(); });
motion.addEventListener("change", event => { paused = event.matches; updatePlayback(); });
document.addEventListener("visibilitychange", updatePlayback);
controls.addEventListener("change", event => {
    if (event.target.id === "accumulation" && !enabled("accumulation")) settled = 0;
    rerender();
    updatePlayback();
});
intensity.addEventListener("input", () => {
    document.getElementById("amount").value = intensity.value + "%";
    rerender();
});
pace.addEventListener("change", () => {
    for (const [feature, seconds] of Object.entries(interval)) {
        deadlines.set(feature, clock + seconds * Number(pace.value) * between(0.65, 1.35) / Math.max(0.2, activity()));
    }
});
for (const button of buttons) button.addEventListener("click", () => play(button.dataset.play));
const seasonAction = document.getElementById("season-action");
function reactSeasonFriend() {
    if (!ready || paused || suspended() || seasonPreview.value === "christmas") return;
    seasonReactions.set(seasonPreview.value, clock);
    rerender();
}
seasonAction.addEventListener("click", reactSeasonFriend);
document.getElementById("season-elements").addEventListener("change", () => {
    seasonAction.disabled = paused || suspended() || !enabled("season-mascot");
    rerender();
});
new ResizeObserver(resize).observe(canvas);
updatePlayback();

Promise.all(["sleigh", "sleigh-wave", "reindeer-flight-0", "reindeer-flight-1", "reindeer-flight-2", "reindeer-flight-3", "crimson-glow", "snowman", "penguin", "reindeer", "tree", "star", "present", "glow", "snowman-blink",
    "snowman-pile", "penguin-surprised", "penguin-step-1", "penguin-step-2", "reindeer-blink", "reindeer-step-1", "reindeer-step-2"].map(name => new Promise((resolve, reject) => {
    const image = new Image();
    image.onload = () => { sprites[name] = image; resolve(); };
    image.onerror = () => reject(new Error("Could not load " + name + " artwork."));
    image.src = "../Sources/TinySeasons/ChristmasArt/" + name + ".png";
})).concat(loadSeasonArt())).then(() => {
    for (const [index, feature] of ["penguins", "reindeer", "stars", "santa", "presents"].entries()) {
        deadlines.set(feature, between(2, 3) + index * 2.6);
    }
    ready = true;
    canvas.dataset.ready = "true";
    resize();
    updatePlayback();
}).catch(error => {
    const status = document.getElementById("status");
    status.textContent = error.message;
    status.hidden = false;
});
