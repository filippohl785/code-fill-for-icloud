import React from "react";
import { AbsoluteFill, Img, staticFile } from "remotion";
import { colors, fontFamily } from "./lib";

// GitHub social preview (1280×640): shown when a link to the repository is shared.
// Content stays well inside the edges, which some sites crop.
export const SocialPreview: React.FC = () => (
  <AbsoluteFill style={{
    background: `radial-gradient(90% 90% at 35% 45%, #1D1F23 0%, ${colors.spaceEdge} 100%)`,
    fontFamily, display: "flex", flexDirection: "row", alignItems: "center", justifyContent: "center", gap: 64,
  }}>
    <Img src={staticFile("icon.png")} style={{ width: 300, height: 300 }} />
    <div style={{ width: 680 }}>
      <div style={{ fontSize: 68, fontWeight: 600, letterSpacing: -1.6, color: colors.text, lineHeight: 1.05 }}>
        Code Fill for iCloud
      </div>
      <div style={{ marginTop: 22, fontSize: 31, fontWeight: 500, letterSpacing: -0.3, color: colors.secondary, lineHeight: 1.3 }}>
        Types the iCloud Passwords code<br />into Firefox for you.
      </div>
      <div style={{ marginTop: 30, fontSize: 23, fontWeight: 500, color: colors.tertiary }}>
        Free and open source · macOS 13 or later
      </div>
    </div>
  </AbsoluteFill>
);
