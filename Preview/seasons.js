"use strict";

// Palette and motion are independent of the Christmas actors and desktop chrome.
const seasonalScenes = {
    winter: { light: "#f0fbff", glow: "#c8e3eb", effect: "snow" },
    spring: { light: "#fff2c9", glow: "#efb8c6", effect: "petal" },
    summer: { light: "#fff4b4", glow: "#e9ff96", effect: "firefly" },
    autumn: { light: "#ffe8a5", glow: "#ecad67", effect: "leaf" }
};

const seasonArt = {};
const seasonReactions = new Map();
const rootedTrees = {};
const seasonNames = {winter: "Frost fox", spring: "Blossom rabbit", summer: "Pond turtle", autumn: "Harvest owl"};

function loadSeasonArt() {
    return Promise.all(Object.keys(seasonalScenes).flatMap(season =>
        ["tree", "friend", "detail", "landscape", "motion-0", "motion-1", "motion-2", "motion-3"].map(part => new Promise((resolve, reject) => {
            const name = season + "-" + part;
            const image = new Image();
            image.onload = () => {
                seasonArt[name] = image;
                if (part === "tree") rootedTrees[season] = featherTrunk(image);
                resolve();
            };
            image.onerror = () => reject(new Error("Could not load " + name + " artwork."));
            image.src = "./SeasonArt/" + name + (part === "landscape" ? ".webp" : ".png");
        }))));
}

function featherTrunk(image) {
    const sprite = document.createElement("canvas");
    sprite.width = image.naturalWidth;
    sprite.height = image.naturalHeight;
    const painter = sprite.getContext("2d");
    painter.drawImage(image, 0, 0);
    const fade = painter.createLinearGradient(0, sprite.height * 0.958, 0, sprite.height);
    fade.addColorStop(0, "#0000");
    fade.addColorStop(0.72, "#0009");
    fade.addColorStop(1, "#000");
    painter.globalCompositeOperation = "destination-out";
    painter.fillStyle = fade;
    painter.fillRect(0, sprite.height * 0.958, sprite.width, sprite.height * 0.042);
    return sprite;
}

function drawRootedTree(ctx, name, x, floor, height, direction, drawLandscape) {
    const image = rootedTrees[name];
    const width = image.width * height / image.height;
    seasonShadow(ctx, x, floor - height * 0.008, height * 0.42, 0.33);
    seasonShadow(ctx, x, floor - height * 0.01, height * 0.12, 0.62);
    ctx.save();
    ctx.translate(x, floor);
    ctx.scale(direction, 1);
    ctx.drawImage(image, -width / 2, -height, width, height);
    ctx.restore();

    // Let the real snow, grass, or leaf litter occlude the lowest roots.
    const edge = height * 0.12;
    ctx.save();
    ctx.beginPath();
    ctx.moveTo(x - edge, floor + 2);
    for (let i = 0; i <= 16; i++) {
        const position = i / 16;
        const fringe = Math.sin(position * Math.PI) * (0.36 + ((i * 13) % 9) / 11);
        ctx.lineTo(x - edge + position * edge * 2, floor - height * 0.026 * fringe);
    }
    ctx.lineTo(x + edge, floor + 2);
    ctx.closePath();
    ctx.clip();
    drawLandscape();
    ctx.restore();
}

function wildlifePose(name, w, h, time, reaction) {
    const floor = h * 0.93;
    const height = Math.min(h * 0.085, w * 0.075) * ((preferences()?.size ?? 100) / 100);
    if (name === "autumn") {
        const flight = reaction >= 0 && reaction < 3.2 ? reaction : time % 19 - 12;
        if (flight < 0 || flight >= 3.2) {
            return { x: w * 0.63, y: floor, height, art: "autumn-friend", direction: 1, lift: 0 };
        }
        const progress = flight / 3.2;
        const lift = Math.sin(Math.PI * progress) * h * 0.33;
        const phase = Math.floor(flight * 13.5) % 4;
        return { x: w * (0.63 - Math.sin(progress * Math.PI * 2) * 0.17),
            y: floor - lift, height: height * 1.35, art: "autumn-motion-" + phase, direction: 1, lift };
    }

    const pace = { winter: 0.47, spring: 0.38, summer: 0.19 }[name];
    const travel = time * pace;
    const direction = Math.cos(travel) < 0 ? -1 : 1;
    const span = w * 0.18;
    const x = w * 0.5 + Math.sin(travel) * span;
    const turn = Math.floor((travel + Math.PI / 2) / Math.PI);
    const distance = span * (2 * turn + Math.sin(travel) * direction);
    const stride = Math.max(16, height * (name === "summer" ? 0.62 : 1.15));
    const cycle = ((distance / stride) % 1 + 1) % 1;
    const pausedAtTurn = Math.abs(Math.cos(travel)) < 0.1;
    const phase = Math.floor(cycle * 4);
    const hop = name === "spring" && !pausedAtTurn ? Math.sin(cycle * Math.PI) * height * 0.17 : 0;
    const greeting = reaction >= 0 && reaction < 0.78 ? Math.sin(reaction / 0.78 * Math.PI) * height * 0.16 : 0;
    return { x, y: floor - hop - greeting, height,
        art: name + "-motion-" + (pausedAtTurn ? 0 : phase), direction, lift: hop + greeting };
}

function drawSeasonSprite(ctx, name, x, floor, height, direction = 1) {
    const image = seasonArt[name];
    const width = image.naturalWidth * height / image.naturalHeight;
    ctx.save();
    ctx.translate(x, floor);
    ctx.scale(direction, 1);
    ctx.drawImage(image, -width / 2, -height, width, height);
    ctx.restore();
    return width;
}

function seasonShadow(ctx, x, y, width, opacity) {
    ctx.save();
    ctx.translate(x, y);
    ctx.scale(width / 2, Math.max(2, width * 0.08));
    const shade = ctx.createRadialGradient(0, 0, 0, 0, 0, 1);
    shade.addColorStop(0, "#101822");
    shade.addColorStop(1, "#10182200");
    ctx.globalAlpha = opacity;
    ctx.fillStyle = shade;
    ctx.fillRect(-1, -1, 2, 2);
    ctx.restore();
}

const seasonalParticles = Array.from({ length: 84 }, (_, index) => ({
    x: ((index * 71) % 173) / 173,
    y: ((index * 43) % 127) / 127,
    phase: index * 2.39996,
    scale: 0.62 + ((index * 31) % 57) / 61
}));

function paintSeason(ctx, name, w, h, time, strength, reducedQuality, showsFoliage = true, showsMascot = true) {
    const palette = seasonalScenes[name];
    const landscape = seasonArt[name + "-landscape"];
    const scale = Math.max(w / landscape.naturalWidth, h / landscape.naturalHeight);
    const backdropWidth = landscape.naturalWidth * scale;
    const backdropHeight = landscape.naturalHeight * scale;
    const drawLandscape = () => ctx.drawImage(landscape, (w - backdropWidth) / 2,
        h - backdropHeight, backdropWidth, backdropHeight);
    drawLandscape();

    const floor = h * 0.93;
    const treeHeight = Math.min(h * 0.51, w * 0.32);
    const artScale = Math.max(0.48, h / 610);
    const reaction = time - (seasonReactions.get(name) ?? -Infinity);
    const pose = wildlifePose(name, w, h, time, reaction);
    const characterX = pose.x;
    const characterY = pose.y - pose.height / 2;
    if (showsFoliage) {
        drawRootedTree(ctx, name, w * 0.14, floor, treeHeight, 1, drawLandscape);
        drawRootedTree(ctx, name, w * 0.84, floor - h * 0.04, treeHeight * 0.83, -1, drawLandscape);
        drawSeasonSprite(ctx, name + "-detail", w * 0.25, floor + h * 0.02, h * 0.042);
        drawSeasonSprite(ctx, name + "-detail", w * 0.75, floor + h * 0.01, h * 0.033);
    }
    if (showsMascot) {
        seasonShadow(ctx, characterX, floor, pose.height * 1.55, Math.max(0.02, 0.30 - pose.lift / 105));
        const animalWidth = drawSeasonSprite(ctx, pose.art, characterX, pose.y, pose.height, pose.direction);
        target("season-friend", characterX, characterY, Math.max(32, animalWidth + 12), Math.max(32, pose.height + 12));
        if (reaction < 1.3) {
            for (let i = 0; i < 7; i++) {
                const angle = i * Math.PI * 2 / 7;
                const radius = (15 + reaction * 65) * artScale;
                ctx.globalAlpha = Math.max(0, 1 - reaction / 1.3);
                ctx.fillStyle = i % 2 ? palette.light : palette.glow;
                ctx.beginPath();
                ctx.arc(characterX + Math.cos(angle) * radius, characterY + Math.sin(angle) * radius,
                    (2 + i % 2) * artScale, 0, Math.PI * 2);
                ctx.fill();
            }
            ctx.globalAlpha = 1;
        }

    }

    const count = Math.round(seasonalParticles.length * strength * (reducedQuality ? 0.5 : 1));
    const speed = { snow: 0.055, petal: 0.085, firefly: -0.025, leaf: 0.12 }[palette.effect];
    for (let i = 0; i < count; i++) {
        const p = seasonalParticles[i];
        const y = ((p.y + time * speed * p.scale) % 1 + 1) % 1;
        const x = ((p.x + Math.sin(time * 0.8 + p.phase) * 0.055 + time * 0.012) % 1 + 1) % 1;
        ctx.save();
        ctx.translate(x * w, y * h);
        ctx.rotate(p.phase + time * 1.4);
        ctx.globalAlpha = palette.effect === "firefly" ? 0.25 + 0.62 * Math.sin(time + p.phase) ** 2 : 0.72;
        ctx.fillStyle = palette.glow;
        ctx.beginPath();
        if (palette.effect === "snow" || palette.effect === "firefly") {
            ctx.arc(0, 0, p.scale * 2.3, 0, Math.PI * 2);
        } else {
            ctx.moveTo(-5 * p.scale, 0);
            ctx.quadraticCurveTo(1, -7 * p.scale, 6 * p.scale, 0);
            ctx.quadraticCurveTo(0, 5 * p.scale, -5 * p.scale, 0);
        }
        ctx.fill();
        ctx.restore();
    }
}
