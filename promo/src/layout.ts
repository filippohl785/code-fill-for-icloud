// World layout (a 1920×1080 "desktop"), shared by both scenarios.

export const desktop = { w: 1920, h: 1080, menuBarH: 30 };

export const browser = { x: 220, y: 110, w: 1240, h: 800, tabsH: 40, toolbarH: 46 };

export const popup = {
  w: 360,
  h: 300,
  x: browser.x + browser.w - 16 - 360,
  y: browser.y + browser.tabsH + browser.toolbarH + 6,
};

export const box = { w: 44, h: 56, gap: 10, top: popup.y + 150 };
export const boxesLeft = popup.x + (popup.w - (6 * box.w + 5 * box.gap)) / 2;
export const boxCenter = (i: number) => ({
  x: boxesLeft + i * (box.w + box.gap) + box.w / 2,
  y: box.top + box.h / 2,
});
export const boxesCenter = { x: popup.x + popup.w / 2, y: box.top + box.h / 2 };

export const card = { x: 1490, y: 300, w: 420, h: 250 };
export const cardDigit = { cell: 30, groupGap: 18, size: 46, y: card.y + 150 };
export const cardDigitCenter = (i: number) => {
  const total = 6 * cardDigit.cell + cardDigit.groupGap;
  const start = card.x + card.w / 2 - total / 2;
  return { x: start + i * cardDigit.cell + (i >= 3 ? cardDigit.groupGap : 0) + cardDigit.cell / 2, y: cardDigit.y };
};

/** The menu bar cloud icon (Code Fill's status item). */
export const statusItem = { x: 1648, y: desktop.menuBarH / 2, size: 18 };

export const CODE = "482917";

/** Code boxes on the app icon, in the icon's 1024 design space (y down). */
export const iconBoxes = { centerX: 512, centerY: 662, w: 92, step: 106 };
