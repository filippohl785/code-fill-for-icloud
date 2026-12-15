import React from "react";
import { colors, easeOut, fontFamily, progress } from "./lib";

/** "Code Fill for iCloud" + "Free and open source for macOS", under the icon. */
export const EndTitle: React.FC<{ t: number; at: number }> = ({ t, at }) => {
  const a = progress(t, at, at + 0.9, easeOut);
  const b = progress(t, at + 0.35, at + 1.25, easeOut);
  return (
    <div style={{ position: "absolute", left: 0, right: 0, top: 712, textAlign: "center", fontFamily }}>
      <div style={{
        fontSize: 84, fontWeight: 600, letterSpacing: -2, color: colors.text, opacity: a,
        filter: `blur(${(1 - a) * 12}px)`, transform: `translateY(${(1 - a) * 22}px)`,
      }}>Code Fill for iCloud</div>
      <div style={{
        marginTop: 18, fontSize: 34, fontWeight: 500, letterSpacing: -0.4, color: colors.secondary, opacity: b,
        filter: `blur(${(1 - b) * 10}px)`, transform: `translateY(${(1 - b) * 18}px)`,
      }}>Free and open source for macOS</div>
    </div>
  );
};
