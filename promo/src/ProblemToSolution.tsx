import React from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { statusItem } from "./layout";
import { camTransform, cameraAt, easeCamera, easeOut, FPS, mix, progress, toScreen } from "./lib";
import { Backdrop, CloudGlyph, Headline, TopScrim, World, WorldState } from "./World";
import { EndTitle } from "./EndTitle";

// Scenario A — problem → solution, one continuous camera move.
//  0.0  the whole desktop: "Using Firefox with iCloud Passwords on your Mac?"
//  1.5  the extension popup opens, camera drifts in; Apple's card slides in
//  2.8  "Tired of typing the code again and again?"
//  6.0  digits lift off the card and land in the boxes; popup unlocks
//  8.8  camera arcs up to the menu bar, the icon shows its check mark:
//       "Automatically. Privately. On your Mac."
// 12.0  the menu bar cloud grows into the app icon; title

const both = { cx: 1497, cy: 337 };
const menu = { cx: statusItem.x, cy: statusItem.y - 20 / 3 };

const keys = [
  { t: 0, cx: 900, cy: 540, z: 0.97 },
  { t: 2.0, cx: 1010, cy: 470, z: 1.08 },
  { t: 3.9, ...both, z: 1.55 },
  { t: 8.8, ...both, z: 1.49 },
  { t: 10.5, ...menu, z: 3.0, dip: 0.38 },
  { t: 12.2, ...menu, z: 3.08 },
];

export const ProblemToSolution: React.FC = () => {
  const t = useCurrentFrame() / FPS;
  const cam = cameraAt(t, keys);

  const s: WorldState = {
    t,
    popupIn: progress(t, 1.5, 2.2, easeOut),
    cardIn: progress(t, 2.6, 3.7, easeOut),
    cardOut: progress(t, 8.05, 8.6),
    digitsStart: 6.0,
    unlock: progress(t, 7.75, 8.35),
    statusHighlight: progress(t, 10.75, 11.05, easeOut) * (1 - progress(t, 12.0, 12.3)),
    statusCheck: progress(t, 11.0, 11.4, easeOut),
  };

  // Ending: the menu bar cloud becomes the app icon.
  const end = progress(t, 12.0, 13.35, easeCamera);
  const worldFade = progress(t, 12.0, 12.75);
  // Centre of the menu bar cloud (upper part of the 20 px glyph).
  const start = toScreen(cameraAt(12.0, keys), statusItem.x, statusItem.y - 3.7);
  const glyphW0 = ((15 / 18) * 20 * 564 / 544) * cameraAt(12.0, keys).z;
  const iconSize = 400;
  const iconCenter = { x: 960, y: 440 };
  // The cloud inside the icon: 564/1024 of its width, centred 72/1024 above the icon centre.
  const S = mix((glyphW0 * 1024) / 564, iconSize, end);
  const glyphCenter = { x: mix(start.x, iconCenter.x, end), y: mix(start.y, iconCenter.y - (72 / 1024) * iconSize, end) };
  const box = { x: glyphCenter.x - S / 2, y: glyphCenter.y + (72 / 1024) * S - S / 2 };
  const iconIn = progress(t, 12.55, 13.35, easeOut);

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
      <Headline text="Using Firefox with iCloud Passwords on your Mac?" t={t} inAt={0.35} outAt={2.45} />
      <Headline text="Tired of typing the code again and again?" t={t} inAt={2.8} outAt={5.45} />
      <Headline text="Code Fill types it for you." t={t} inAt={5.75} outAt={8.85} />
      <Headline text="Automatically. Privately. On your Mac." t={t} inAt={10.05} outAt={11.95} y={300} />

      {t >= 12.0 && (
        <div style={{ position: "absolute", left: box.x, top: box.y, width: S, height: S }}>
          <Img src={staticFile("icon.png")} style={{
            position: "absolute", inset: 0, width: S, height: S, opacity: iconIn,
            transform: `scale(${mix(0.92, 1, iconIn)})`,
          }} />
          <div style={{
            position: "absolute", left: (230 / 1024) * S, top: (240 / 1024) * S, opacity: 1 - iconIn,
          }}>
            <CloudGlyph size={(564 / 1024) * S} color="#FFFFFF" />
          </div>
        </div>
      )}
      <EndTitle t={t} at={13.0} />
    </AbsoluteFill>
  );
};

