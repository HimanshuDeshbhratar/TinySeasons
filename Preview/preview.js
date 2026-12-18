"use strict";

const canvas = document.getElementById("scene");
const context = canvas.getContext("2d");
const desktop = document.getElementById("desktop");
const wallpaper = document.getElementById("wallpaper");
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
const flakes = flakeLayers.map(layer => Array.from({ length: layer.count }, () => ({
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
        const count = Math.round(layer.count * number() * (quality.value === "low" ? 0.5 : 1));
        for (let index = 0; index < count; index++) {
            const flake = flakes[depth][index];
            flake.y = (flake.y + dt * layer.speed * flake.speed / height) % 1;
            const wind = (Math.sin(clock * 0.7 + flake.phase) * 13 + Math.sin(clock * 0.22) * 8 + 7) * (depth + 1);
            flake.x = (flake.x + dt * wind / width + 1) % 1;
        }

        context.globalAlpha = layer.opacity;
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
    }
    context.globalAlpha = 1;
}

function tree(x, scale) {
    const y = height - 8 - 82.5 * scale;
    drawSprite("tree", x, y, scale);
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
    if (!ready || paused || suspended() || !enabled(feature)) return;
    const direction = feature === "santa" || Math.random() > 0.5 ? 1 : -1;
    actors.set(feature, { start: clock, direction, anchor: between(0.34, 0.69) });
}

function stride(name, elapsed) {
    const phase = elapsed % 4.3;
    if (phase > 4.17) return name + "-blink";
    return [name + "-step-1", name, name + "-step-2", name][Math.floor(phase / 0.13) % 4];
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
            drawSprite("present", width * actor.anchor, -20 + (ground + 20) * fall ** 2 - bounce, 0.8, fall * Math.PI * 2);
        }
    } else {
        const santa = feature === "santa";
        const margin = santa ? 224 : 55;
        const speed = santa ? 155 : feature === "penguins" ? 60 : 85;
        const fraction = elapsed * speed / (width + margin * 2);
        if (fraction >= 1) return false;
        const x = actor.direction === 1 ? -margin + fraction * (width + margin * 2) :
            width + margin - fraction * (width + margin * 2);
        context.globalAlpha = Math.min(1, fraction * 12, (1 - fraction) * 12);
        if (santa) {
            const y = height * 0.31 + Math.sin(elapsed * 1.8) * 14;
            const fade = context.globalAlpha;
            const sparkCount = quality.value === "low" ? 6 : 15;
            for (let i = 0; i < sparkCount; i++) {
                const age = (elapsed * 1.1 + i / sparkCount) % 1;
                context.globalAlpha = fade * (1 - age) * 0.73;
                drawSprite("glow", x - 44 - age * 95, y + 12 + Math.sin(i * 4.7) * age * 22, 0.38 + age * 0.12);
            }
            context.globalAlpha = fade;
            drawSprite("sleigh", x, y, 0.91);
            context.strokeStyle = "#ecac7d";
            context.beginPath();
            context.moveTo(x + 32, y);
            context.quadraticCurveTo(x + 115, y + 21, x + 203, y - 15);
            context.stroke();
            for (let i = 0; i < 3; i++) {
                drawSprite(stride("reindeer", elapsed + i * 0.1), x + 88 + i * 54, y - 4 - i * 3 + Math.sin(elapsed * 10 + i) * 4, 0.57);
            }
        } else {
            const penguin = feature === "penguins";
            const y = height - (penguin ? 31 : 45) + Math.sin(elapsed * 14) * 2.8;
            drawSprite(stride(penguin ? "penguin" : "reindeer", elapsed), x, y, penguin ? 0.53 : 0.61,
                Math.sin(elapsed * 12) * 0.1, actor.direction);
        }
    }
    context.globalAlpha = 1;
    return true;
}

function render(dt) {
    context.clearRect(0, 0, width, height);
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
        tree(width * 0.14, 0.71);
        tree(width * 0.85, 0.89);
    }
    if (enabled("snowmen")) {
        const blink = clock % 4.9 > 4.76;
        const hop = Math.max(0, 1 - Math.abs(clock % 9 - 7.2) * 3) * 7;
        drawSprite(blink ? "snowman-blink" : "snowman", width * 0.29, height - 45 - hop, 0.69, Math.sin(clock * 1.2) * 0.047);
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
    pause.setAttribute("aria-pressed", String(paused));
    for (const button of buttons) button.disabled = paused || suspended() || !enabled(button.dataset.play);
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
wallpaper.addEventListener("change", updateDesktop);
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
new ResizeObserver(resize).observe(canvas);
updatePlayback();

Promise.all(["sleigh", "snowman", "penguin", "reindeer", "tree", "star", "present", "glow", "snowman-blink",
    "penguin-blink", "penguin-step-1", "penguin-step-2", "reindeer-blink", "reindeer-step-1", "reindeer-step-2"].map(name => new Promise((resolve, reject) => {
    const image = new Image();
    image.onload = () => { sprites[name] = image; resolve(); };
    image.onerror = () => reject(new Error("Could not load " + name + " artwork."));
    image.src = "../Sources/TinySeasons/ChristmasArt/" + name + ".png";
}))).then(() => {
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
