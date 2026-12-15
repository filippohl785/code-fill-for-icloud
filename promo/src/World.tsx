import React from "react";
import { AbsoluteFill } from "remotion";
import {
  browser, box, boxCenter, boxesLeft, card, cardDigit, cardDigitCenter, CODE, desktop, popup, statusItem,
} from "./layout";
import { colors, easeInOut, easeOut, fontFamily, mix, progress } from "./lib";

export type WorldState = {
  t: number;
  popupIn: number;        // 0..1
  cardIn: number;         // 0..1
  cardOut: number;        // 0..1
  digitsStart: number;    // seconds; Infinity = not yet
  unlock: number;         // 0..1, popup switches to the password list
  statusHighlight: number; // 0..1, menu bar icon is "active"
  statusCheck?: number;    // 0..1, menu bar icon shows the unlocked check mark
};

export const STAGGER = 0.13;
export const FLIGHT = 0.62;

/** 0..1 flight progress of digit i. */
export const flightOf = (s: WorldState, i: number) =>
  progress(s.t, s.digitsStart + i * STAGGER, s.digitsStart + i * STAGGER + FLIGHT, easeInOut);

const abs = (x: number, y: number, w: number, h: number): React.CSSProperties => ({
  position: "absolute", left: x, top: y, width: w, height: h,
});

// ---------------------------------------------------------------- glyphs

export const CloudGlyph: React.FC<{ size: number; color: string; cut?: string }> = ({ size, color, cut }) => (
  // The app's cloud silhouette (same geometry as scripts/make-icon.swift), y flipped.
  <svg width={size} height={size * 0.62} viewBox="230 240 564 400" style={{ display: "block" }}>
    <g fill={color}>
      <circle cx={512} cy={414} r={175} />
      <circle cx={360} cy={494} r={120} />
      <circle cx={672} cy={479} r={135} />
      <rect x={240} y={384} width={544} height={230} rx={115} />
    </g>
    {cut && [0, 1, 2, 3].map((i) => (
      <rect key={i} x={318 + i * 102} y={470} width={78} height={92} rx={18} fill={cut} />
    ))}
  </svg>
);

/** The app's menu bar icon, same geometry as src/Artwork.swift (18 pt, y down):
 *  cloud above a row of four boxes; unlocked, the last two give way to a check. */
export const MenuBarGlyph: React.FC<{ size: number; check: number; bg: string }> = ({ size, check, bg }) => (
  <svg width={size} height={size} viewBox="0 0 18 18" style={{ display: "block" }}>
    <svg x={1.5} y={0.5} width={15} height={10.3} viewBox="240 239 544 375" preserveAspectRatio="none">
      <g fill="#FFFFFF">
        <circle cx={512} cy={414} r={175} />
        <circle cx={360} cy={494} r={120} />
        <circle cx={672} cy={479} r={135} />
        <rect x={240} y={384} width={544} height={230} rx={115} />
      </g>
    </svg>
    {[0, 1, 2, 3].map((i) => (
      <rect key={i} x={1.5 + i * (3.2 + 2.2 / 3)} y={12.2} width={3.2} height={4.6} rx={0.9}
        fill="#FFFFFF" opacity={i >= 2 ? 1 - check : 1} />
    ))}
    {check > 0 && (
      <g opacity={check}>
        <circle cx={13.9} cy={13.6} r={4.6} fill={bg} />
        <path d="M11.3 13.5 L13.1 15.4 L16.7 11.3" fill="none" stroke="#FFFFFF" strokeWidth={1.7}
          strokeLinecap="round" strokeLinejoin="round" />
      </g>
    )}
  </svg>
);

const KeyGlyph: React.FC<{ size: number; color: string }> = ({ size, color }) => (
  <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke={color} strokeWidth={1.8}
    strokeLinecap="round" strokeLinejoin="round">
    <circle cx="8" cy="12" r="4" />
    <path d="M12 12h9M18 12v3M21 12v2" />
  </svg>
);

// ---------------------------------------------------------------- desktop parts

const MenuBar: React.FC<{ highlight: number; check: number }> = ({ highlight, check }) => (
  <div style={{
    ...abs(0, 0, desktop.w, desktop.menuBarH),
    background: "rgba(36,37,41,0.92)", borderBottom: `1px solid ${colors.hairline}`,
    display: "flex", alignItems: "center", fontFamily, fontSize: 13, color: colors.text,
  }}>
    <span style={{ marginLeft: 22, fontWeight: 700 }}>Firefox</span>
    {["File", "Edit", "View", "History", "Bookmarks", "Tools", "Window", "Help"].map((m) => (
      <span key={m} style={{ marginLeft: 18, fontWeight: 500, opacity: 0.92 }}>{m}</span>
    ))}
    <div style={{
      position: "absolute", left: statusItem.x - 15, top: 3, width: 30, height: 24, borderRadius: 6,
      background: `rgba(255,255,255,${0.2 * highlight})`,
      display: "flex", alignItems: "center", justifyContent: "center",
    }}>
      <MenuBarGlyph size={20} check={check} bg={`rgb(${Math.round(mix(36, 80, highlight))},${Math.round(mix(37, 81, highlight))},${Math.round(mix(41, 84, highlight))})`} />
    </div>
    <span style={{ position: "absolute", right: 22, fontWeight: 500 }}>Tue 9:41</span>
  </div>
);

const TrafficLights: React.FC = () => (
  <div style={{ position: "absolute", left: 16, top: 14, display: "flex", gap: 8 }}>
    {["#FF5F57", "#FEBC2E", "#28C840"].map((c) => (
      <div key={c} style={{ width: 12, height: 12, borderRadius: 6, background: c }} />
    ))}
  </div>
);

const BrowserWindow: React.FC<{ extensionActive: boolean }> = ({ extensionActive }) => {
  const { x, y, w, h, tabsH, toolbarH } = browser;
  return (
    <div style={{
      ...abs(x, y, w, h), borderRadius: 12, overflow: "hidden", background: colors.windowBg,
      border: `1px solid ${colors.hairline}`,
      boxShadow: "0 40px 90px rgba(0,0,0,0.55), 0 8px 24px rgba(0,0,0,0.35)", fontFamily,
    }}>
      {/* tab strip */}
      <div style={{ ...abs(0, 0, w, tabsH), background: "#18191B" }}>
        <TrafficLights />
        <div style={{
          position: "absolute", left: 90, top: 6, width: 240, height: tabsH - 6, borderRadius: "8px 8px 0 0",
          background: colors.chrome, color: colors.text, fontSize: 13, display: "flex", alignItems: "center",
          paddingLeft: 14,
        }}>Sign in · Example</div>
      </div>
      {/* toolbar */}
      <div style={{
        ...abs(0, tabsH, w, toolbarH), background: colors.chrome, borderBottom: `1px solid ${colors.hairline}`,
      }}>
        <div style={{ position: "absolute", left: 18, top: 12, color: colors.tertiary, fontSize: 18 }}>‹ ›</div>
        <div style={{
          position: "absolute", left: 110, right: 110, top: 8, height: 30, borderRadius: 8,
          background: "#1C1D20", color: colors.secondary, fontSize: 14, display: "flex",
          alignItems: "center", paddingLeft: 14,
        }}>example.com/sign-in</div>
        <div style={{
          position: "absolute", right: 22, top: 9, width: 30, height: 28, borderRadius: 7,
          background: extensionActive ? "rgba(255,255,255,0.14)" : "transparent",
          display: "flex", alignItems: "center", justifyContent: "center",
        }}>
          <KeyGlyph size={18} color={colors.text} />
        </div>
      </div>
      {/* page */}
      <div style={{ ...abs(0, tabsH + toolbarH, w, h - tabsH - toolbarH), background: "#232428" }}>
        <div style={{ position: "absolute", left: 120, top: 150, width: 420 }}>
          <div style={{ color: colors.text, fontSize: 34, fontWeight: 600, letterSpacing: -0.5 }}>Sign in</div>
          <div style={{ color: colors.secondary, fontSize: 16, marginTop: 10 }}>to continue to Example</div>
          {["you@example.com", ""].map((v, i) => (
            <div key={i} style={{
              marginTop: i === 0 ? 40 : 14, height: 48, borderRadius: 10, background: "#2C2D31",
              border: `1px solid ${i === 1 ? "rgba(10,132,255,0.8)" : colors.hairline}`,
              color: v ? colors.text : colors.tertiary, fontSize: 16, display: "flex", alignItems: "center",
              paddingLeft: 16,
            }}>{v || "Password"}</div>
          ))}
          <div style={{
            marginTop: 26, height: 46, width: 140, borderRadius: 10, background: colors.accent, color: "#fff",
            fontSize: 16, fontWeight: 600, display: "flex", alignItems: "center", justifyContent: "center",
          }}>Continue</div>
        </div>
      </div>
    </div>
  );
};

// ---------------------------------------------------------------- extension popup

const Popup: React.FC<{ s: WorldState }> = ({ s }) => {
  const enter = s.popupIn;
  const u = s.unlock;
  const filled = CODE.split("").map((_, i) => flightOf(s, i) >= 1);
  const nextEmpty = filled.indexOf(false);
  const caretOn = Math.floor(s.t / 0.5) % 2 === 0;
  return (
    <div style={{
      ...abs(popup.x, popup.y, popup.w, popup.h), borderRadius: 12, background: colors.panel,
      border: "1px solid rgba(255,255,255,0.12)", fontFamily, overflow: "hidden",
      boxShadow: "0 24px 60px rgba(0,0,0,0.5), 0 4px 14px rgba(0,0,0,0.35)",
      opacity: enter, transform: `translateY(${(1 - enter) * -10}px) scale(${mix(0.97, 1, enter)})`,
      transformOrigin: "85% 0%",
    }}>
      <div style={{ position: "absolute", left: 22, top: 22, display: "flex", alignItems: "center", gap: 12 }}>
        <div style={{
          width: 32, height: 32, borderRadius: 8, background: "linear-gradient(#4A4D55, #33363C)",
          display: "flex", alignItems: "center", justifyContent: "center",
        }}><KeyGlyph size={18} color="#fff" /></div>
        <div style={{ color: colors.text, fontSize: 17, fontWeight: 600 }}>iCloud Passwords</div>
      </div>

      {/* locked: code entry */}
      <div style={{
        position: "absolute", inset: 0, opacity: 1 - u,
        transform: `translateY(${-14 * u}px)`, filter: `blur(${u * 6}px)`,
      }}>
        <div style={{
          position: "absolute", left: 22, right: 22, top: 74, color: colors.secondary, fontSize: 14,
          lineHeight: 1.45,
        }}>Enter the verification code shown on your Mac to turn on AutoFill.</div>
        {CODE.split("").map((d, i) => {
          const x = boxesLeft + i * (box.w + box.gap) - popup.x;
          const active = filled[i] || i === nextEmpty;
          return (
            <div key={i} style={{
              ...abs(x, box.top - popup.y, box.w, box.h), borderRadius: 9, background: "#1F2023",
              border: `${filled[i] ? 2 : 1.5}px solid ${active ? colors.accent : "rgba(255,255,255,0.16)"}`,
              display: "flex", alignItems: "center", justifyContent: "center",
              color: colors.text, fontSize: 28, fontWeight: 600, fontVariantNumeric: "tabular-nums",
            }}>
              {filled[i] ? d : null}
              {i === nextEmpty && caretOn && s.digitsStart === Infinity && (
                <div style={{ width: 2, height: 26, background: colors.text, borderRadius: 1 }} />
              )}
            </div>
          );
        })}
      </div>

      {/* unlocked: saved passwords */}
      <div style={{
        position: "absolute", left: 0, right: 0, top: 70, opacity: u,
        transform: `translateY(${(1 - u) * 16}px)`, filter: `blur(${(1 - u) * 6}px)`,
      }}>
        <div style={{ marginLeft: 22, color: colors.secondary, fontSize: 13, fontWeight: 500 }}>
          Passwords for example.com
        </div>
        {[["you@example.com", "Personal"], ["work@example.com", "Work"]].map(([user, tag], i) => (
          <div key={user} style={{
            margin: "12px 14px 0", height: 58, borderRadius: 10,
            background: i === 0 ? "rgba(10,132,255,0.22)" : "rgba(255,255,255,0.04)",
            display: "flex", alignItems: "center", paddingLeft: 14, gap: 14,
          }}>
            <div style={{
              width: 34, height: 34, borderRadius: 17, background: i === 0 ? colors.accent : "#4A4D55",
              color: "#fff", fontSize: 15, fontWeight: 600, display: "flex", alignItems: "center",
              justifyContent: "center",
            }}>{user[0].toUpperCase()}</div>
            <div>
              <div style={{ color: colors.text, fontSize: 15, fontWeight: 500 }}>{user}</div>
              <div style={{ color: colors.secondary, fontSize: 12, marginTop: 2 }}>{tag} · ••••••••••</div>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
};

// ---------------------------------------------------------------- Apple's card

const Card: React.FC<{ s: WorldState }> = ({ s }) => {
  const p = s.cardIn;
  const out = s.cardOut;
  return (
    <div style={{
      ...abs(card.x, card.y, card.w, card.h), borderRadius: 14, background: "#2F3034",
      border: "1px solid rgba(255,255,255,0.12)", fontFamily,
      boxShadow: "0 30px 70px rgba(0,0,0,0.55), 0 6px 18px rgba(0,0,0,0.35)",
      opacity: p * (1 - out),
      transform: `translateX(${(1 - p) * 90}px) scale(${mix(0.96, 1, p) * mix(1, 0.94, out)})`,
      filter: `blur(${(1 - p) * 10 + out * 6}px)`,
    }}>
      <div style={{
        position: "absolute", left: 22, top: 22, width: 44, height: 44, borderRadius: 11,
        background: "linear-gradient(#5B5F68, #3A3D44)", display: "flex", alignItems: "center",
        justifyContent: "center",
      }}><KeyGlyph size={24} color="#fff" /></div>
      <div style={{ position: "absolute", left: 82, top: 22, right: 22 }}>
        <div style={{ color: colors.text, fontSize: 15, fontWeight: 600 }}>Enable Password AutoFill for Firefox</div>
        <div style={{ color: colors.secondary, fontSize: 13, marginTop: 6, lineHeight: 1.4 }}>
          Enter this verification code in Firefox.
        </div>
      </div>
      {CODE.split("").map((d, i) => {
        const c = cardDigitCenter(i);
        const lifted = flightOf(s, i) > 0;
        return (
          <div key={i} style={{
            position: "absolute", left: c.x - card.x - cardDigit.cell / 2, top: c.y - card.y - 30,
            width: cardDigit.cell, height: 60, display: "flex", alignItems: "center", justifyContent: "center",
            color: colors.text, fontSize: cardDigit.size, fontWeight: 600, fontVariantNumeric: "tabular-nums",
            opacity: lifted ? 0.32 : 1,
          }}>{d}</div>
        );
      })}
      <div style={{
        position: "absolute", right: 20, bottom: 18, width: 84, height: 30, borderRadius: 8,
        background: "rgba(255,255,255,0.12)", color: colors.text, fontSize: 14, fontWeight: 500,
        display: "flex", alignItems: "center", justifyContent: "center",
      }}>Done</div>
    </div>
  );
};

// ---------------------------------------------------------------- flying digits

const FlyingDigits: React.FC<{ s: WorldState }> = ({ s }) => (
  <>
    {CODE.split("").map((d, i) => {
      const p = flightOf(s, i);
      if (p <= 0 || p >= 1) return null;
      const from = cardDigitCenter(i);
      const to = boxCenter(i);
      // A low arc: out through the card's left edge (clear of its title), up into the box.
      const ctrl = { x: (from.x + to.x) / 2, y: Math.min(from.y, to.y) - 40 };
      const q = 1 - p;
      const x = q * q * from.x + 2 * q * p * ctrl.x + p * p * to.x;
      const y = q * q * from.y + 2 * q * p * ctrl.y + p * p * to.y;
      const scale = mix(1, 28 / cardDigit.size, easeOut(p));
      return (
        <div key={i} style={{
          position: "absolute", left: x - 30, top: y - 30, width: 60, height: 60,
          display: "flex", alignItems: "center", justifyContent: "center",
          color: colors.text, fontFamily, fontSize: cardDigit.size, fontWeight: 600,
          fontVariantNumeric: "tabular-nums", transform: `scale(${scale})`,
          textShadow: "0 8px 20px rgba(0,0,0,0.45)",
        }}>{d}</div>
      );
    })}
  </>
);

// ---------------------------------------------------------------- the world

export const World: React.FC<{ s: WorldState }> = ({ s }) => (
  <div style={{ position: "absolute", left: 0, top: 0, width: desktop.w, height: desktop.h }}>
    {/* the "screen": a dark desktop with rounded corners floating in space */}
    <div style={{
      ...abs(0, 0, desktop.w, desktop.h), borderRadius: 28, overflow: "hidden",
      background: "radial-gradient(120% 90% at 50% 30%, #2C2F35 0%, #1F2126 60%, #191A1E 100%)",
      boxShadow: "0 0 0 1px rgba(255,255,255,0.06)",
    }}>
      <BrowserWindow extensionActive={s.popupIn > 0.5} />
      <MenuBar highlight={s.statusHighlight} check={s.statusCheck ?? 0} />
    </div>
    <Popup s={s} />
    <Card s={s} />
    <FlyingDigits s={s} />
  </div>
);

export const Backdrop: React.FC = () => (
  <AbsoluteFill style={{
    background: `radial-gradient(90% 80% at 50% 45%, ${colors.space} 0%, ${colors.spaceEdge} 100%)`,
  }} />
);

/** Darkens the top of the frame a little, so headlines read cleanly over UI. */
export const TopScrim: React.FC = () => (
  <AbsoluteFill style={{
    background: "linear-gradient(to bottom, rgba(12,13,15,0.92) 0px, rgba(12,13,15,0.6) 190px, rgba(12,13,15,0) 330px)",
  }} />
);

export const Headline: React.FC<{
  text: string; t: number; inAt: number; outAt: number; y?: number; size?: number; color?: string;
}> = ({ text, t, inAt, outAt, y = 150, size = 64, color = colors.text }) => {
  const pin = progress(t, inAt, inAt + 0.8, easeOut);
  const pout = progress(t, outAt, outAt + 0.55, easeInOut);
  if (pin <= 0 || pout >= 1) return null;
  return (
    <div style={{
      position: "absolute", left: 0, right: 0, top: y - size * 0.7, textAlign: "center",
      fontFamily, fontSize: size, fontWeight: 600, letterSpacing: -size * 0.022, color,
      opacity: pin * (1 - pout), filter: `blur(${(1 - pin) * 12 + pout * 8}px)`,
      transform: `translateY(${(1 - pin) * 24 - pout * 12}px)`,
    }}>{text}</div>
  );
};
