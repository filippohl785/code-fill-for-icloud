import React from "react";
import { AbsoluteFill, Img, staticFile, useCurrentFrame } from "remotion";
import { box, boxesCenter, iconBoxes } from "./layout";
import { camTransform, cameraAt, easeCamera, easeOut, FPS, mix, progress } from "./lib";
import { Backdrop, Headline, TopScrim, World, WorldState } from "./World";
import { EndTitle } from "./EndTitle";

// Scenario B — from the icon into action and back, one continuous zoom.
//  0.0  the app icon appears
//  1.9  camera dives into the icon's code boxes, which become Firefox's popup
//  4.3  camera glides right, Apple's card slides in
//  6.2  digits fly from the card into the boxes
//  9.8  camera pulls out of the filled boxes: they are the icon's boxes again; title

/** Screen position the code boxes are held at while the zoom hands over. */
const BOX_Y = 668;
/** World zoom that makes the popup's boxes as big as the icon's at size S. */
const zForIcon = (S: number) => ((iconBoxes.w / 1024) * S) / box.w;
const S0 = 430;      // icon size at rest
const Z0 = zForIcon(S0);
const ZTIGHT = 2.1;  // camera zoom on the popup

const camFor = (z: number) => ({ cx: boxesCenter.x, cy: boxesCenter.y - (BOX_Y - 540) / z, z });
const k0 = camFor(ZTIGHT);
const both = { cx: 1497, cy: 337 };

const keys = [
  { t: 3.6, ...k0 },
  { t: 4.3, ...k0, z: 2.04 },
  { t: 5.9, ...both, z: 1.55 },
  { t: 8.6, ...both, z: 1.5 },
  { t: 9.8, ...k0 },
];

export const IconIntoAction: React.FC = () => {
  const t = useCurrentFrame() / FPS;

  // One master zoom through the dive (1.9–3.6 s) and the pull-out (9.8–11.6 s).
  const dive = progress(t, 1.9, 3.6, easeCamera);
  const back = progress(t, 9.8, 11.6, easeCamera);
  const inWorld = t >= 1.9 && t < 11.6;
  const Z = t < 3.6 ? Math.exp(mix(Math.log(Z0), Math.log(ZTIGHT), dive))
    : t >= 9.8 ? Math.exp(mix(Math.log(ZTIGHT), Math.log(Z0), back)) : 0;
  const cam = t >= 3.6 && t < 9.8 ? cameraAt(t, keys) : camFor(Z || ZTIGHT);

  // Icon: size follows the master zoom while handing over, else rests.
  const settle = progress(t, 11.4, 12.4, easeCamera);
  const S = inWorld || (t >= 9.8 && t < 11.6) ? Z * (S0 / Z0) : t < 1.9 ? mix(S0 * 0.97, S0, progress(t, 0, 1.9)) : mix(S0, 400, settle);
  const restBoxY = 540 + ((iconBoxes.centerY - 512) / 1024) * S;
  const boxY = t < 3.6 ? mix(restBoxY, BOX_Y, dive) : t < 11.6 ? mix(BOX_Y, restBoxY, back) : restBoxY;
  const iconCenterY = (t >= 11.4 ? mix(540, 440, settle) - 540 : 0) + boxY - ((iconBoxes.centerY - 512) / 1024) * S;
  const iconOpacity = progress(t, 0.1, 1.1, easeOut) * (1 - progress(t, 2.75, 3.2)) + progress(t, 10.05, 10.55);
  const iconBlur = t < 9.8
    ? (1 - progress(t, 0.1, 1.1, easeOut)) * 16 + progress(t, 2.75, 3.2) * 8
    : (1 - progress(t, 10.05, 10.55)) * 8;
  const worldOpacity = progress(t, 2.8, 3.25) * (1 - progress(t, 10.1, 10.6));

  const s: WorldState = {
    t,
    popupIn: 1,
    cardIn: progress(t, 4.8, 5.9, easeOut),
    cardOut: progress(t, 8.1, 8.7),
    digitsStart: 6.2,
    unlock: 0,
    statusHighlight: 0,
  };

  return (
    <AbsoluteFill>
      <Backdrop />
      {worldOpacity > 0 && (
        <AbsoluteFill style={{
          transform: camTransform(cam), transformOrigin: "0 0", opacity: worldOpacity,
          filter: `blur(${(1 - worldOpacity) * 8}px)`,
        }}>
          <World s={s} />
        </AbsoluteFill>
      )}
      {iconOpacity > 0.001 && (
        <Img src={staticFile("icon.png")} style={{
          position: "absolute", width: S, height: S, left: 960 - S / 2, top: iconCenterY - S / 2,
          opacity: Math.min(1, iconOpacity), filter: `blur(${iconBlur}px)`,
        }} />
      )}

      <TopScrim />
      <Headline text="Firefox asks for a code." t={t} inAt={3.35} outAt={5.55} />
      <Headline text="Code Fill types it for you." t={t} inAt={6.05} outAt={9.0} />
      <EndTitle t={t} at={12.05} />
    </AbsoluteFill>
  );
};
