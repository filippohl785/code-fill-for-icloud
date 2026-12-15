import React from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { statusItem } from "./layout";
import { camTransform, cameraAt, colors, easeCamera, easeOut, FPS, mix, progress, toScreen } from "./lib";
import { Backdrop, CloudGlyph, Headline, TopScrim, World, WorldState } from "./World";
import { EndTitle } from "./EndTitle";

// Scenario A — problem → solution, one continuous camera move.
//  0.0  tight on the extension popup: "Firefox wants the code. Again."
//  3.0  camera glides right, Apple's card slides in with the code
//  5.0  digits lift off the card and land in the boxes; popup unlocks
//  7.8  camera arcs up to the menu bar: "Automatically. Privately. On your Mac."
// 11.0  the menu bar cloud grows into the app icon; title

const popupCenter = { cx: 1264, cy: 319 };
const both = { cx: 1497, cy: 337 };
const menu = { cx: statusItem.x, cy: statusItem.y - 20 / 3 };

const keys = [
  { t: 0, ...popupCenter, z: 2.16 },
  { t: 3.0, ...popupCenter, z: 2.04 },
  { t: 4.7, ...both, z: 1.55 },
  { t: 7.8, ...both, z: 1.49 },
  { t: 9.5, ...menu, z: 3.0, dip: 0.38 },
  { t: 11.2, ...menu, z: 3.08 },
];

export const ProblemToSolution: React.FC = () => {
  const t = useCurrentFrame() / FPS;
  const cam = cameraAt(t, keys);

  const s: WorldState = {
    t,
    popupIn: progress(t, 0.15, 0.85, easeOut),
    cardIn: progress(t, 3.3, 4.4, easeOut),
    cardOut: progress(t, 7.05, 7.6),
    digitsStart: 5.0,
    unlock: progress(t, 6.75, 7.35),
    statusHighlight: progress(t, 9.75, 10.05, easeOut) * (1 - progress(t, 11.0, 11.3)),
  };

  // Ending: the menu bar cloud becomes the app icon.
  const end = progress(t, 11.0, 12.35, easeCamera);
  const worldFade = progress(t, 11.0, 11.75);
  const start = toScreen(cameraAt(11.0, keys), statusItem.x, statusItem.y);
  const glyphW0 = 20 * cameraAt(11.0, keys).z;
  const iconSize = 400;
  const iconCenter = { x: 960, y: 440 };
  // The cloud inside the icon: 564/1024 of its width, centred 72/1024 above the icon centre.
  const S = mix((glyphW0 * 1024) / 564, iconSize, end);
  const glyphCenter = { x: mix(start.x, iconCenter.x, end), y: mix(start.y, iconCenter.y - (72 / 1024) * iconSize, end) };
  const box = { x: glyphCenter.x - S / 2, y: glyphCenter.y + (72 / 1024) * S - S / 2 };
  const iconIn = progress(t, 11.55, 12.35, easeOut);

  return (
    <AbsoluteFill style={{ opacity: progress(t, 0, 0.45) }}>
      <Backdrop />
      <AbsoluteFill style={{
        transform: camTransform(cam), transformOrigin: "0 0",
        opacity: 1 - worldFade, filter: `blur(${worldFade * 10}px)`,
      }}>
        <World s={s} />
      </AbsoluteFill>

      <TopScrim />
      <Headline text="Firefox wants the code. Again." t={t} inAt={0.45} outAt={2.85} />
      <Headline text="Code Fill types it for you." t={t} inAt={4.95} outAt={7.85} />
      <Headline text="Automatically. Privately. On your Mac." t={t} inAt={9.05} outAt={10.95} y={300} />

      {t >= 11.0 && (
        <div style={{ position: "absolute", left: box.x, top: box.y, width: S, height: S }}>
          <Img src={staticFile("icon.png")} style={{
            position: "absolute", inset: 0, width: S, height: S, opacity: iconIn,
            transform: `scale(${mix(0.92, 1, iconIn)})`,
          }} />
          <div style={{
            position: "absolute", left: (230 / 1024) * S, top: (240 / 1024) * S, opacity: 1 - iconIn,
          }}>
            <CloudGlyph size={(564 / 1024) * S} color="#FFFFFF" cut={iconIn > 0 ? undefined : colors.space} />
          </div>
        </div>
      )}
      <EndTitle t={t} at={12.0} />
    </AbsoluteFill>
  );
};

