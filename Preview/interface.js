"use strict";

// Preview preferences drive the same controls and Canvas scene throughout this page.
const ui = window.previewPreferences = {
    enabled: true, activity: 100, size: 100, speed: 100, fps: 60, appearance: "system",
    mode: "desktop", displays: "all", pauseUntil: 0
};
const menuButton = document.getElementById("open-menu");
const panel = document.getElementById("status-panel");
const settingsContent = document.getElementById("settings-content");
const settingsNav = document.getElementById("settings-nav");
const pauseChoice = document.getElementById("pause-choice");
const mediaAppearance = matchMedia("(prefers-color-scheme: dark)");
let page = "General";
let welcomeStep = 0;
let pauseTimeout;

const catalog = [
    ["Christmas Wonderland", "Snowfall, warm lights and a sleigh in the sky.", "", ""],
    ["Winter", "Frost and quiet winter skies.", "#182f56,#357783", "M2 19 10 5l4 7 3-4 5 11z"],
    ["Spring", "New leaves and drifting petals.", "#143f3b,#396a51", "M12 21V9m0 6C3 15 3 9 3 9c6 0 9 2 9 6zm0-3c0-5 4-7 9-7 0 4-4 7-9 7z"],
    ["Summer", "Long evenings and golden light.", "#81432b,#9d722b", "M12 1v4m0 14v4M1 12h4m14 0h4M4 4l3 3m10 10 3 3m0-16-3 3M7 17l-3 3M18 12a6 6 0 1 1-12 0 6 6 0 0 1 12 0z"],
    ["Autumn", "Amber leaves on a gentle breeze.", "#652b36,#925739", "M4 20C3 6 13 3 21 3c0 10-4 17-17 17zm0 0L16 8"],
    ["Halloween", "A moonlit evening of little surprises.", "#23213e,#4b3863", "M16 3a9 9 0 1 0 5 13 8 8 0 0 1-5-13z"],
    ["Valentine's Day", "A soft blush and small gestures.", "#620c28,#a42543", "M12 21 4 13C-3 5 8 0 12 7c4-7 15-2 8 6z"],
    ["Diwali", "Lamplight and warm festive colour.", "#6b183d,#a45a31", "M3 14h18c-1 4-4 7-9 7s-8-3-9-7zm9-3C7 9 12 3 12 2c4 4 4 6 0 9z"],
    ["Holi", "Playful clouds of spring colour.", "#3c326c,#7e3b69", "M9 3v12m-6-6h12m3 3v8m-4-4h8"]
];

for (const [index, [title, description, colors, path]] of catalog.entries()) {
    const card = document.createElement("article");
    card.className = "theme-card";
    if (index < 5) card.dataset.seasonId = index ? title.toLowerCase() : "christmas";
    card.innerHTML = (index === 0 ? '<div class="theme-art christmas-art" aria-hidden="true"></div>' :
        '<div class="theme-art" aria-hidden="true" style="background:linear-gradient(135deg,' + colors + ')">' +
        '<svg class="theme-symbol" viewBox="0 0 24 24"><path d="' + path + '"/></svg></div>') +
        '<h3>' + title + '</h3><p>' + description + '</p><small>' + (index ? "Coming Soon" : "Active") + "</small>";
    if (index >= 1 && index <= 4) {
        const thumbnail = card.querySelector(".theme-art");
        thumbnail.classList.add("season-thumbnail");
        const mascot = document.createElement("img");
        mascot.src = "./SeasonArt/" + title.toLowerCase() + "-friend.png";
        mascot.alt = "";
        thumbnail.replaceChildren(mascot);
        const preview = document.createElement("button");
        preview.type = "button";
        preview.className = "season-card-action";
        preview.textContent = "Preview " + title;
        preview.onclick = () => {
            document.getElementById("gallery-dialog").close();
            seasonPreview.value = title.toLowerCase();
            seasonPreview.dispatchEvent(new Event("change"));
        };
        card.append(preview);
    } else if (index === 0) {
        const preview = document.createElement("button");
        preview.type = "button";
        preview.className = "season-card-action";
        preview.textContent = "Preview Christmas";
        preview.onclick = () => {
            document.getElementById("gallery-dialog").close();
            seasonPreview.value = "christmas";
            seasonPreview.dispatchEvent(new Event("change"));
        };
        card.append(preview);
    }
    document.getElementById("theme-grid").append(card);
}

const characterNames = { santa: "Santa", snowmen: "Snowmen", penguins: "Penguins", reindeer: "Reindeer" };
for (const [key, label] of Object.entries(characterNames)) {
    const button = document.createElement("button");
    button.type = "button";
    button.dataset.featureButton = key;
    button.textContent = label;
    button.onclick = () => document.getElementById(key).click();
    document.getElementById("quick-characters").append(button);
}

function showMenu(show) {
    panel.hidden = !show;
    menuButton.setAttribute("aria-expanded", String(show));
    if (show) {
        const anchor = menuButton.getBoundingClientRect();
        panel.style.left = Math.max(10, Math.min(anchor.left, innerWidth - panel.offsetWidth - 10)) + "px";
        panel.style.top = Math.max(8, Math.min(anchor.bottom + 6, innerHeight - panel.offsetHeight - 8)) + "px";
        panel.querySelector("button").focus();
    }
}

menuButton.onclick = () => showMenu(panel.hidden);
document.addEventListener("pointerdown", event => {
    if (!panel.hidden && !panel.contains(event.target) && !menuButton.contains(event.target)) showMenu(false);
});
document.addEventListener("keydown", event => {
    if (event.key === "Escape" && !panel.hidden) { showMenu(false); menuButton.focus(); }
});
window.addEventListener("resize", () => { if (!panel.hidden) showMenu(false); });

for (const btn of document.querySelectorAll("[data-open]")) {
    btn.onclick = () => {
        showMenu(false);
        if (btn.dataset.open === "welcome") setWelcomeStep(0);
        document.getElementById(btn.dataset.open + "-dialog").showModal();
    };
}
for (const btn of document.querySelectorAll("[data-close]")) btn.onclick = () => btn.closest("dialog").close();

const checkbox = (label, key) => '<label class="setting-row">' + label + '<input type="checkbox" data-pref="' + key + '"></label>';
const slider = (label, key, min, max) => '<label class="setting-row">' + label + '<input type="range" data-pref="' + key + '" min="' + min + '" max="' + max + '"></label>';
const selection = (label, key, items) => '<label class="setting-row">' + label +
    '<select data-pref="' + key + '">' + items.map(([value, name]) => '<option value="' + value + '">' + name + '</option>').join("") + '</select></label>';
const feature = (label, key) => '<label class="setting-row">' + label + '<input type="checkbox" data-feature="' + key + '"></label>';
const seasonFeatures = () => [
    ["season-foliage", "Trees and decorations"],
    ["season-mascot", seasonNames[seasonPreview.value]],
    ["season-effects", "Ambient effects"]
].map(([key, label]) => feature(label, key)).join("");

function updateSeasonInterface() {
    const season = seasonPreview.value;
    const christmas = season === "christmas";
    const art = panel.querySelector(".theme-art");
    art.classList.toggle("christmas-art", christmas);
    art.classList.toggle("season-thumbnail", !christmas);
    art.replaceChildren();
    art.style.backgroundImage = christmas ? "" :
        'linear-gradient(0deg, #12203644, transparent), url("./SeasonArt/' + season + '-landscape.webp")';
    if (!christmas) {
        const mascot = document.createElement("img");
        mascot.src = "./SeasonArt/" + season + "-friend.png";
        mascot.alt = "";
        art.append(mascot);
    }
    document.getElementById("active-preview-name").textContent = document.getElementById("preview-title").textContent;
    document.getElementById("quick-effect-label").textContent = christmas ? "Snowfall intensity" : "Effect intensity";
    document.getElementById("quick-characters").hidden = !christmas;
    document.getElementById("quick-accumulation").hidden = !christmas;
    const quick = document.getElementById("quick-season");
    quick.hidden = christmas;
    quick.innerHTML = christmas ? "" : seasonFeatures();
    for (const card of document.querySelectorAll("[data-season-id]")) {
        const active = card.dataset.seasonId === season;
        card.classList.toggle("active-theme-card", active);
        card.querySelector("small").textContent = active ? "Active preview" :
            card.dataset.seasonId === "christmas" ? "Available" : "Coming Soon on macOS";
        card.querySelector(".season-card-action").hidden = active;
    }
    showPage(page);
    if (!panel.hidden) showMenu(true);
}

const pages = {
    General: () => '<h3>Startup</h3><div class="setting-row">Launch at login <small>macOS app only</small></div>' +
        checkbox("Enable animations", "enabled") + '<div class="setting-row">Automatic theme switching <small>Coming Soon</small></div>' +
        '<h3>Desktop</h3>' + selection("Display mode", "mode", [["desktop", "Desktop only"], ["floating", "Above windows"]]) +
        '<div class="setting-row">Multiple displays <small>macOS app only</small></div>',
    Appearance: () => '<h3>Interface</h3>' + selection("Appearance", "appearance", [["system", "System"], ["light", "Light"], ["dark", "Dark"]]) +
        '<h3>Animation</h3>' + slider("Character size", "size", 60, 150) + slider("Animation intensity", "activity", 0, 100) +
        slider(seasonPreview.value === "christmas" ? "Snowfall intensity" : "Effect intensity", "snow", 0, 100) +
        slider("Animation speed", "speed", 50, 150) + '<h3>Characters and decorations</h3>' +
        (seasonPreview.value === "christmas" ? Object.entries(characterNames).map(([key, name]) => feature(name, key)).join("") +
        feature("Christmas trees", "trees") + feature("Twinkling lights", "lights") + feature("Snowfall", "snowfall") +
        feature("Snow accumulation", "accumulation") + '<h3>Special events</h3>' +
        feature("Shooting stars", "stars") + feature("Christmas presents", "presents") : seasonFeatures()),
    Performance: () => '<h3>Rendering</h3>' + checkbox("Low Power Mode", "lowPower") +
        selection("Frame-rate limit", "fps", [[24, "24 fps"], [30, "30 fps"], [60, "60 fps"]]) +
        '<h3>Pausing</h3><div class="setting-row">Inactive desktop session <small>macOS app only</small></div>' +
        '<div class="setting-row">Reduce Motion <small>Follows browser preference</small></div>',
    About: () => '<div class="brand-row"><img alt="" src="../Sources/TinySeasons/Branding/app-icon.png"><h3>TinySeasons</h3></div>' +
        '<p>Version 0.3.0</p><p>Original TinySeasons artwork and animation. The macOS app also uses Apple system symbols.</p>'
};

function showPage(name) {
    page = name;
    settingsContent.innerHTML = pages[name]();
    for (const button of settingsNav.children) button.setAttribute("aria-current", String(button.textContent === page));
    sync();
}
for (const name of Object.keys(pages)) {
    const button = document.createElement("button");
    button.type = "button";
    button.textContent = name;
    button.onclick = () => showPage(name);
    settingsNav.append(button);
}

function getPref(key) {
    if (key === "snow") return intensity.value;
    if (key === "lowPower") return quality.value === "low";
    return ui[key];
}

function sync() {
    for (const control of document.querySelectorAll("[data-pref]")) {
        const value = getPref(control.dataset.pref);
        if (control.type === "checkbox") control.checked = value;
        else control.value = String(value);
    }
    for (const control of document.querySelectorAll("[data-feature]")) control.checked = enabled(control.dataset.feature);
    for (const button of document.querySelectorAll("[data-feature-button]")) {
        button.setAttribute("aria-pressed", String(enabled(button.dataset.featureButton)));
    }
    const light = ui.appearance === "light" || (ui.appearance === "system" && !mediaAppearance.matches);
    document.documentElement.classList.toggle("light", light);
    appearance.textContent = light ? "Dark appearance" : "Light appearance";
    appearance.setAttribute("aria-pressed", String(light));
    desktop.classList.toggle("floating", ui.mode === "floating");
    rerender();
}

document.addEventListener("input", event => {
    const control = event.target;
    const key = control.dataset.pref;
    if (!key) return;
    if (key === "snow") {
        intensity.value = control.value;
        intensity.dispatchEvent(new Event("input", { bubbles: true }));
    } else if (key === "lowPower") {
        quality.value = control.checked ? "low" : "full";
    } else {
        ui[key] = control.type === "checkbox" ? control.checked :
            control.type === "range" || key === "fps" ? Number(control.value) : control.value;
    }
    sync();
    updatePlayback();
});
document.addEventListener("change", event => {
    if (event.target.dataset.feature) document.getElementById(event.target.dataset.feature).click();
    if (event.target === quality || event.target.closest("#features, #season-elements")) sync();
});
intensity.addEventListener("input", sync);
appearance.addEventListener("click", () => {
    ui.appearance = document.documentElement.classList.contains("light") ? "light" : "dark";
    sync();
});
mediaAppearance.addEventListener("change", sync);

pauseChoice.onchange = () => {
    if (!pauseChoice.value) return;
    clearTimeout(pauseTimeout);
    const delay = Number(pauseChoice.value) * 1000;
    ui.pauseUntil = delay ? Date.now() + delay : 0;
    pauseChoice.selectedIndex = delay ? pauseChoice.options.length - 1 : 0;
    if (delay) pauseTimeout = setTimeout(() => { ui.pauseUntil = 0; pauseChoice.selectedIndex = 0; updatePlayback(); }, delay);
    updatePlayback();
};
document.getElementById("simulate-quit").onclick = () => {
    ui.enabled = false;
    showMenu(false);
    sync();
    updatePlayback();
};

function setWelcomeStep(step) {
    welcomeStep = step;
    document.getElementById("welcome-title").textContent = step ? "Make it yours" : "Welcome to TinySeasons";
    document.getElementById("welcome-copy").textContent = step ?
        "Use the TinySeasons button in the menu bar to return to these controls." :
        "Bring your desktop to life with a little seasonal magic.";
    document.getElementById("welcome-preferences").hidden = !step;
    document.getElementById("welcome-back").hidden = !step;
    document.getElementById("welcome-next").textContent = step ? "Finish" : "Continue";
    sync();
}
document.getElementById("welcome-back").onclick = () => setWelcomeStep(0);
document.getElementById("welcome-next").onclick = () => {
    if (!welcomeStep) { setWelcomeStep(1); return; }
    document.getElementById("welcome-dialog").close();
    updatePlayback();
};
seasonPreview.addEventListener("change", updateSeasonInterface);
updateSeasonInterface();
