// Mountain v7.7, once per account (Plasma records it): the taskbar floats like a Mac dock, as new accounts get it from
// the layout. It still docks to the screen edge while a window is maximized.
panels().forEach(panel => { if (panel.location === "bottom") panel.floating = true; });
