// One Windows 11 style taskbar like the owner's desktop: start and apps in the middle, tray and two-line clock on the right.
// The top bar (CPU/RAM) is off by default; the "Top Bar On/Off" app adds it. Apps keep their menus inside their windows.
// opt() skips applets that are not installed so a missing one never breaks the panel.
const known = (typeof knownWidgetTypes !== "undefined") ? knownWidgetTypes : null;
const opt = (p, id) => {
    if (known === null) { try { return p.addWidget(id); } catch (e) { return null; } }
    return known.indexOf(id) >= 0 ? p.addWidget(id) : null;
};
// empty taskbar space: Mountain's (right-click = Task Manager, like Windows), Plasma's spacer if it is missing
const spacer = (p, expanding, length) => {
    const s = opt(p, "org.mountain.taskbarspace") || opt(p, "org.kde.plasma.panelspacer");
    if (s) { s.currentConfigGroup = ["General"]; s.writeConfig("expanding", expanding); if (length) s.writeConfig("length", length); }
};

const panel = new Panel();
panel.location = "bottom";
panel.height = 48; // Windows 11 taskbar
// v7.7 Mac x Windows: the Windows taskbar floats like a Mac dock (rounded, off the screen edge); it docks to the edge by
// itself while a window is maximized (Plasma's own floating panel; old accounts: contents/updates/mountain-floating-dock.js)
panel.floating = true;
panel.lengthMode = "fill";
panel.opacity = "translucent";
panel.hiding = "none";
// flyouts float 8 px off the taskbar and the screen edge with all corners rounded, like Windows 11 (Plasma 6.8+)
if ("floatingApplets" in panel) panel.floatingApplets = true;

spacer(panel, false, Math.round(gridUnit * 9)); // balances the tray so start + apps sit in the middle
spacer(panel, true);
// Windows 11 style start menu (vendored Menu 11 Enhanced: pins and icon are its defaults); Kickoff if it is missing.
if (!opt(panel, "menu.11.enhanced")) {
    const kickoff = panel.addWidget("org.kde.plasma.kickoff");
    kickoff.currentConfigGroup = ["General"];
    kickoff.writeConfig("icon", "mountain-logo");
    kickoff.writeConfig("showActionButtonCaptions", true);
}
// pinned apps come from kde-profile/default/xdg/kicker-extra-favoritesrc

const tasks = panel.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", [
    "applications:org.mozilla.firefox.desktop",
    "applications:org.kde.dolphin.desktop",
    "applications:dev.vencord.Vesktop.desktop",
    "applications:steam.desktop",
    "applications:com.microsoft.Edge.desktop",
    "applications:com.microsoft.VSCode.desktop",
    "applications:org.onlyoffice.desktopeditors.desktop",
    "applications:org.kde.konsole.desktop"
]);
tasks.writeConfig("showOnlyCurrentDesktop", false);
// only as wide as its icons: the empty taskbar around them is Mountain's space (right-click = Task Manager), not the task list's
tasks.writeConfig("fill", false);
spacer(panel, true);

const tray = panel.addWidget("org.kde.plasma.systemtray");
// Windows 11 quick settings replace the separate network/volume/battery/Bluetooth/brightness icons;
// the stock applets stay enabled behind the tray's ^ expander.
tray.currentConfigGroup = ["General"];
const stock = ["org.kde.plasma.networkmanagement", "org.kde.plasma.volume", "org.kde.plasma.battery",
               "org.kde.plasma.bluetooth", "org.kde.plasma.brightness"];
const list = key => String(tray.readConfig(key, "")).split(",").filter(s => s);
// The tray already enabled its default applets while it was added, the bell among them: take the bell out
// (it sits on the taskbar right of the clock) and keep it "known" so the tray never enables it again.
const bellId = "org.kde.plasma.notifications";
// Plasma's language button switches on a click; Mountain's opens the Windows language list (same script in
// shells/org.kde.plasma.desktop/contents/updates/mountain-keyboardlayout.js for accounts made before v7.2)
const kdeKbd = "org.kde.plasma.keyboardlayout", mtKbd = "org.mountain.keyboardlayout";
const extra = list("extraItems").filter(id => id !== bellId && id !== kdeKbd);
stock.concat([mtKbd]).forEach(id => { if (extra.indexOf(id) < 0) extra.push(id); });
const knownItems = list("knownItems");
[bellId, kdeKbd, mtKbd].forEach(id => { if (knownItems.indexOf(id) < 0) knownItems.push(id); });
tray.writeConfig("extraItems", extra);
tray.writeConfig("knownItems", knownItems);
tray.writeConfig("hiddenItems", stock);
tray.writeConfig("reverseIconOrder", true); // Windows order: the ^ expander first, then the icons
tray.reloadConfig();
const quick = opt(panel, "org.mountain.quicksettings"); // network, volume and battery icons; click for the flyout
if (quick) quick.globalShortcut = "Meta+A"; // Windows' quick-settings shortcut
const clock = panel.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", true);
clock.writeConfig("dateDisplayFormat", "BelowTime"); // two lines, like the Windows taskbar
// shortcut: a fixed US order with a 4-digit year (Qt has no "locale short date, long year"); Mountain's session is en_US.
clock.writeConfig("dateFormat", "custom");
clock.writeConfig("customDateFormat", "M/d/yyyy");
clock.writeConfig("autoFontAndSize", false); // ~13 px time like Windows' 12 px, instead of filling the 48 px taskbar
clock.writeConfig("fontSize", 10);
clock.writeConfig("fontWeight", 400); // the fixed-font path reads this; its default (50) is ultra-thin in Qt 6
const bell = opt(panel, "org.kde.plasma.notifications"); // notification center right of the clock, like Windows 11
if (bell) bell.globalShortcut = "Meta+N";
// the thin show-desktop sliver at the far right edge, like Windows; the stock 32 px button if it is missing
if (!opt(panel, "org.mountain.showdesktop")) opt(panel, "org.kde.plasma.showdesktop");

for (const d of desktopsForActivity(currentActivity())) {
    d.wallpaperPlugin = "org.kde.image";
    d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    d.writeConfig("Image", "file:///usr/share/wallpapers/mountain-silk/");
    d.currentConfigGroup = ["General"];
    d.writeConfig("arrangement", 1); // icons in columns from the top left, like Windows
    d.writeConfig("iconSize", 3); // 48 px: Windows 11 "Medium icons" (0-5 = 16, 22, 32, 48, 64, 128 px)
}
