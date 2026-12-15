import { Easing, interpolate } from "remotion";
import { loadFont } from "@remotion/google-fonts/Inter";

export const FPS = 60;
export const WIDTH = 1920;
export const HEIGHT = 1080;

export const { fontFamily } = loadFont("normal", {
  weights: ["400", "500", "600", "700"],
  subsets: ["latin"],
});

export const colors = {
  space: "#141518",
  spaceEdge: "#0C0D0F",
  text: "#F5F5F7",
  secondary: "#A1A1A6",
  tertiary: "#6E6E73",
  accent: "#0A84FF",
  windowBg: "#1E1F22",
  chrome: "#2A2B2F",
  panel: "#2C2D31",
  hairline: "rgba(255,255,255,0.09)",
};

/** Ease used for camera moves: slow in, slow out. */
export const easeCamera = Easing.bezier(0.65, 0, 0.35, 1);
/** Ease for things arriving: quick start, long soft landing. */
export const easeOut = Easing.bezier(0.16, 1, 0.3, 1);
export const easeIn = Easing.bezier(0.7, 0, 0.84, 0);
export const easeInOut = Easing.bezier(0.45, 0, 0.55, 1);

/** 0→1 progress between two times (seconds), clamped and eased. */
export const progress = (t: number, start: number, end: number, ease = easeInOut) =>
  interpolate(t, [start, end], [0, 1], {
    easing: ease,
    extrapolateLeft: "clamp",
    extrapolateRight: "clamp",
  });

export const mix = (a: number, b: number, p: number) => a + (b - a) * p;

export type Cam = { cx: number; cy: number; z: number };
export type CamKey = Cam & { t: number };

/**
 * Camera position at time t from keyframes. Between two keys the move is
 * eased; zoom is interpolated in log space so it feels even. A key with a
 * `dip` makes the camera pull back slightly mid-move (a gentle arc).
 */
export const cameraAt = (t: number, keys: (CamKey & { dip?: number })[]): Cam => {
  if (t <= keys[0].t) return keys[0];
  for (let i = 0; i < keys.length - 1; i++) {
    const a = keys[i];
    const b = keys[i + 1];
    if (t >= a.t && t <= b.t) {
      const p = easeCamera((t - a.t) / (b.t - a.t));
      const lz = mix(Math.log(a.z), Math.log(b.z), p) - (b.dip ?? 0) * Math.sin(Math.PI * p);
      return { cx: mix(a.cx, b.cx, p), cy: mix(a.cy, b.cy, p), z: Math.exp(lz) };
    }
  }
  return keys[keys.length - 1];
};

/** CSS transform that shows world point (cx, cy) at the screen centre. */
export const camTransform = ({ cx, cy, z }: Cam) =>
  `translate(${WIDTH / 2}px, ${HEIGHT / 2}px) scale(${z}) translate(${-cx}px, ${-cy}px)`;

/** World point → screen point for a camera. */
export const toScreen = ({ cx, cy, z }: Cam, x: number, y: number) => ({
  x: WIDTH / 2 + (x - cx) * z,
  y: HEIGHT / 2 + (y - cy) * z,
});

/** Opacity/blur/offset for an element that fades in at `a` and out at `b`. */
export const appear = (t: number, inAt: number, outAt = Infinity, dur = 0.7) => {
  const pin = progress(t, inAt, inAt + dur, easeOut);
  const pout = progress(t, outAt, outAt + dur * 0.8, easeIn);
  return {
    opacity: pin * (1 - pout),
    blur: (1 - pin) * 14 + pout * 10,
    dy: (1 - pin) * 26 - pout * 14,
  };
};
