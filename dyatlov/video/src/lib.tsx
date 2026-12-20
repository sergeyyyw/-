import React from "react";
import {
  AbsoluteFill,
  interpolate,
  random,
  spring,
  useCurrentFrame,
  useVideoConfig,
} from "remotion";
import { theme } from "./theme";

const { w: W, h: H } = theme.size;
export { W, H };

export const clamp = { extrapolateLeft: "clamp", extrapolateRight: "clamp" } as const;

/** smooth 1-D value noise from summed sines, deterministic per seed */
export const wobble = (x: number, seed = 0) =>
  Math.sin(x * 1.0 + seed * 1.7) * 0.5 +
  Math.sin(x * 2.3 + seed * 3.1) * 0.3 +
  Math.sin(x * 5.1 + seed * 0.7) * 0.2;

export const useSec = () => {
  const { fps } = useVideoConfig();
  return (s: number) => Math.round(s * fps);
};

/* ---------------- texture / grade layers ---------------- */

export const Grain: React.FC<{ opacity?: number }> = ({ opacity = 0.16 }) => {
  const frame = useCurrentFrame();
  const seed = frame % 7;
  const noise = `url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='300' height='300'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.85' numOctaves='2' seed='${seed}'/%3E%3CfeColorMatrix type='saturate' values='0'/%3E%3C/filter%3E%3Crect width='300' height='300' filter='url(%23n)'/%3E%3C/svg%3E")`;
  return (
    <AbsoluteFill
      style={{
        pointerEvents: "none",
        backgroundImage: noise,
        backgroundSize: "300px",
        backgroundPosition: `${(frame * 71) % 300}px ${(frame * 37) % 300}px`,
        opacity,
        mixBlendMode: "overlay",
      }}
    />
  );
};

export const Vignette: React.FC<{ strength?: number }> = ({ strength = 0.75 }) => (
  <AbsoluteFill
    style={{
      pointerEvents: "none",
      background: `radial-gradient(ellipse 75% 60% at 50% 48%, transparent 45%, rgba(0,0,0,${strength}) 100%)`,
    }}
  />
);

/** film flicker + slight exposure breathing */
export const Flicker: React.FC = () => {
  const frame = useCurrentFrame();
  const o = 0.04 + 0.035 * (random(`fl${frame}`) - 0.5) + 0.02 * Math.sin(frame * 0.21);
  return <AbsoluteFill style={{ background: "#000", opacity: Math.max(0, o), pointerEvents: "none" }} />;
};

export const Grade: React.FC<{ tint?: string; mode?: "cold" | "warm" | "bw" | "night" }> = ({ mode = "cold" }) => {
  const map = {
    cold: "linear-gradient(180deg, rgba(40,70,100,0.28), rgba(10,20,35,0.35))",
    night: "linear-gradient(180deg, rgba(10,25,50,0.45), rgba(0,5,15,0.6))",
    warm: "linear-gradient(180deg, rgba(120,80,30,0.18), rgba(40,20,5,0.35))",
    bw: "linear-gradient(180deg, rgba(0,0,0,0.05), rgba(0,0,0,0.3))",
  } as const;
  return (
    <AbsoluteFill style={{ background: map[mode], mixBlendMode: "multiply", pointerEvents: "none" }} />
  );
};

/** gate weave + slow push-in + optional handheld */
export const Camera: React.FC<{
  children: React.ReactNode;
  dur: number;
  from?: number;
  to?: number;
  panX?: number;
  panY?: number;
  shake?: number;
  originY?: string;
}> = ({ children, dur, from = 1, to = 1.07, panX = 0, panY = 0, shake = 1.5, originY = "50%" }) => {
  const frame = useCurrentFrame();
  const p = interpolate(frame, [0, dur], [0, 1], { ...clamp, easing: theme.ease.soft });
  const s = from + (to - from) * p;
  const sx = shake * (wobble(frame * 0.09, 1) + 0.4 * wobble(frame * 0.31, 4));
  const sy = shake * (wobble(frame * 0.08, 2) + 0.4 * wobble(frame * 0.27, 7));
  const rot = shake * 0.05 * wobble(frame * 0.05, 9);
  return (
    <AbsoluteFill
      style={{
        transform: `translate(${panX * p + sx}px, ${panY * p + sy}px) scale(${s}) rotate(${rot}deg)`,
        transformOrigin: `50% ${originY}`,
      }}
    >
      {children}
    </AbsoluteFill>
  );
};

/* ---------------- atmosphere ---------------- */

export const Snow: React.FC<{
  count?: number;
  speed?: number;
  wind?: number;
  size?: number;
  seed?: string;
  opacity?: number;
  blurFront?: boolean;
}> = ({ count = 140, speed = 3, wind = 1, size = 3, seed = "s", opacity = 0.85, blurFront = true }) => {
  const frame = useCurrentFrame();
  const flakes = new Array(count).fill(0).map((_, i) => {
    const depth = random(`${seed}d${i}`); // 0 far .. 1 near
    const sp = speed * (0.4 + depth * 1.4);
    const x0 = random(`${seed}x${i}`) * (W + 400) - 200;
    const y0 = random(`${seed}y${i}`) * (H + 100);
    const y = ((y0 + frame * sp) % (H + 100)) - 50;
    const x = x0 + frame * wind * (0.5 + depth) + 22 * Math.sin(frame * 0.04 + i);
    const r = size * (0.35 + depth * 1.3);
    return { x: ((x % (W + 400)) + W + 400) % (W + 400) - 200, y, r, depth };
  });
  return (
    <AbsoluteFill style={{ pointerEvents: "none", opacity }}>
      <svg width={W} height={H}>
        <defs>
          <filter id={`sb${seed}`}>
            <feGaussianBlur stdDeviation="2.2" />
          </filter>
        </defs>
        <g fill="#e9eef3">
          {flakes.filter((f) => f.depth < 0.8).map((f, i) => (
            <circle key={i} cx={f.x} cy={f.y} r={f.r} opacity={0.35 + f.depth * 0.5} />
          ))}
        </g>
        <g fill="#f4f7fa" filter={blurFront ? `url(#sb${seed})` : undefined}>
          {flakes.filter((f) => f.depth >= 0.8).map((f, i) => (
            <circle key={i} cx={f.x} cy={f.y} r={f.r * 1.6} opacity={0.8} />
          ))}
        </g>
      </svg>
    </AbsoluteFill>
  );
};

export const Fog: React.FC<{ color?: string; opacity?: number; y?: number; speed?: number; seed?: number }> = ({
  color = "200,215,228",
  opacity = 0.5,
  y = 0.5,
  speed = 0.6,
  seed = 0,
}) => {
  const frame = useCurrentFrame();
  return (
    <AbsoluteFill style={{ pointerEvents: "none", opacity }}>
      {[0, 1, 2, 3].map((i) => {
        const x = ((frame * speed * (0.6 + i * 0.25) + i * 420 + seed * 300) % (W + 1400)) - 900;
        return (
          <div
            key={i}
            style={{
              position: "absolute",
              left: x,
              top: H * y - 260 + i * 70 + 30 * Math.sin(frame * 0.02 + i),
              width: 1300,
              height: 520,
              borderRadius: "50%",
              background: `radial-gradient(ellipse at center, rgba(${color},0.55) 0%, rgba(${color},0) 70%)`,
            }}
          />
        );
      })}
    </AbsoluteFill>
  );
};

/* ---------------- shapes ---------------- */

export const sprucePath = (x: number, base: number, h: number, seed = 0) => {
  const tiers = 7;
  const L: string[] = [];
  const R: string[] = [];
  for (let t = 0; t < tiers; t++) {
    const yTop = base - h + (h * t) / tiers;
    const yBot = Math.min(base - h * 0.04, base - h + (h * (t + 1.35)) / tiers);
    const wBot = (h * 0.36 * (t + 1)) / tiers + 4;
    const j = 1 + 0.15 * Math.sin(seed * 7 + t * 3.3);
    const k = 1 + 0.15 * Math.sin(seed * 5 + t * 2.1);
    if (t > 0) {
      L.push(`${(x - wBot * 0.28 * j).toFixed(1)},${(yTop + 4).toFixed(1)}`);
      R.push(`${(x + wBot * 0.28 * k).toFixed(1)},${(yTop + 4).toFixed(1)}`);
    }
    L.push(`${(x - wBot * j).toFixed(1)},${yBot.toFixed(1)}`);
    R.push(`${(x + wBot * k).toFixed(1)},${yBot.toFixed(1)}`);
  }
  return `M${x},${base - h} L${L.join(" L")} L${x - 5},${base - h * 0.04} L${x - 5},${base} L${x + 5},${base} L${x + 5},${base - h * 0.04} L${R.reverse().join(" L")} Z`;
};

export const Spruce: React.FC<{ x: number; base: number; h: number; seed?: number; fill?: string; snow?: boolean }> = ({
  x,
  base,
  h,
  seed = 0,
  fill = theme.colors.silhouette,
  snow = true,
}) => (
  <g>
    <path d={sprucePath(x, base, h, seed)} fill={fill} />
    {snow &&
      [1, 2, 3, 4, 5].map((t) => {
        const y = base - h + (h * (t + 1.1)) / 7;
        const wb = (h * 0.36 * (t + 1)) / 7;
        return (
          <path
            key={t}
            d={`M${x - wb * 0.85},${y} Q${x},${y - 10 - t} ${x + wb * 0.7},${y + 2}`}
            stroke="#cfd9e2"
            strokeWidth={2 + t * 0.6}
            fill="none"
            opacity={0.55}
            strokeLinecap="round"
          />
        );
      })}
  </g>
);

/** human figure seen from behind with a big rucksack; origin = feet, height ~ 200*scale */
export const Walker: React.FC<{
  x: number;
  y: number;
  s?: number;
  phase?: number;
  fill?: string;
  pack?: boolean;
  poles?: boolean;
  hat?: "cap" | "fur";
}> = ({ x, y, s = 1, phase = 0, fill = theme.colors.silhouette, pack = true, poles = true, hat = "cap" }) => {
  const sw = Math.sin(phase);
  return (
    <g transform={`translate(${x},${y}) scale(${s})`} fill={fill} stroke={fill}>
      {/* legs */}
      <path d={`M-13,-92 L${-15 + sw * 3},-2 L${-3 + sw * 3},-2 L-1,-92 Z`} strokeWidth={0} />
      <path d={`M1,-92 L${3 - sw * 3},-2 L${15 - sw * 3},-2 L13,-92 Z`} strokeWidth={0} />
      {/* skis */}
      <path d={`M${-20 + sw * 3},0 L${-7 + sw * 2},-6`} strokeWidth={4} strokeLinecap="round" />
      <path d={`M${7 - sw * 2},-6 L${20 - sw * 3},0`} strokeWidth={4} strokeLinecap="round" />
      {/* torso / quilted jacket */}
      <path d="M-27,-160 C-34,-130 -30,-105 -22,-86 L22,-86 C30,-105 34,-130 27,-160 C15,-170 -15,-170 -27,-160 Z" strokeWidth={0} />
      {/* arms */}
      <path d={`M-27,-155 C-38,-135 ${-38 + sw * 4},-115 ${-36 + sw * 6},-100`} strokeWidth={11} fill="none" strokeLinecap="round" />
      <path d={`M27,-155 C38,-135 ${38 - sw * 4},-115 ${36 - sw * 6},-100`} strokeWidth={11} fill="none" strokeLinecap="round" />
      {poles && (
        <>
          <path d={`M${-36 + sw * 6},-104 L${-46 + sw * 14},2`} strokeWidth={2.5} fill="none" />
          <path d={`M${36 - sw * 6},-104 L${46 - sw * 14},2`} strokeWidth={2.5} fill="none" />
        </>
      )}
      {/* head + hat */}
      <ellipse cx={0} cy={-178} rx={13} ry={15} strokeWidth={0} />
      {hat === "fur" ? (
        <ellipse cx={0} cy={-186} rx={18} ry={12} strokeWidth={0} />
      ) : (
        <path d="M-14,-182 C-14,-200 14,-200 14,-182 Z" strokeWidth={0} />
      )}
      {/* rucksack */}
      {pack && (
        <path d="M-25,-168 C-30,-140 -30,-112 -24,-96 C-10,-90 10,-90 24,-96 C30,-112 30,-140 25,-168 C10,-176 -10,-176 -25,-168 Z" strokeWidth={0} opacity={1} filter="brightness(0.8)" />
      )}
    </g>
  );
};

export const ridge = (y0: number, amp: number, seed: number, step = 30, freq = 0.004) => {
  let d = `M-50,${H + 50} L-50,${y0}`;
  for (let x = -50; x <= W + 50; x += step) {
    const y = y0 - amp * (wobble(x * freq, seed) + 0.4 * wobble(x * freq * 4, seed + 3));
    d += ` L${x},${y.toFixed(1)}`;
  }
  return d + ` L${W + 50},${H + 50} Z`;
};

/* ---------------- typography ---------------- */

export const ReconLabel: React.FC<{ text?: string }> = ({ text = "РЕКОНСТРУКЦИЯ" }) => (
  <div
    style={{
      position: "absolute",
      top: 250,
      left: 70,
      fontFamily: theme.fonts.mono,
      fontSize: 24,
      letterSpacing: 4,
      color: theme.colors.textDim,
      opacity: 0.8,
      display: "flex",
      alignItems: "center",
      gap: 12,
    }}
  >
    <div style={{ width: 10, height: 10, borderRadius: 5, border: `2px solid ${theme.colors.textDim}` }} />
    {text}
  </div>
);

export const Title: React.FC<{
  text: string;
  hero?: string; // substring painted hero colour
  dur: number;
  delay?: number;
  size?: number;
  top?: number;
  sub?: string;
}> = ({ text, hero, dur, delay = 6, size = 78, top = 380, sub }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const sp = spring({ frame: frame - delay, fps, config: theme.spring.smooth });
  const out = interpolate(frame, [dur - fps * theme.t.exit, dur], [1, 0], { ...clamp, easing: theme.ease.in });
  const ls = interpolate(sp, [0, 1], [18, 5]);
  const parts = hero && text.includes(hero) ? text.split(hero) : [text];
  return (
    <div
      style={{
        position: "absolute",
        top,
        left: 60,
        right: 60,
        textAlign: "center",
        zIndex: 10,
        opacity: sp * out,
        transform: `translateY(${(1 - sp) * 30}px) scale(${0.96 + 0.04 * sp})`,
      }}
    >
      <div
        style={{
          fontFamily: theme.fonts.display,
          fontWeight: 600,
          fontSize: size,
          lineHeight: 1.08,
          letterSpacing: ls,
          color: theme.colors.text,
          textShadow: "0 4px 30px rgba(0,0,0,0.85)",
          textTransform: "uppercase",
        }}
      >
        {parts.length === 2 ? (
          <>
            {parts[0]}
            <span style={{ color: theme.colors.hero }}>{hero}</span>
            {parts[1]}
          </>
        ) : (
          text
        )}
      </div>
      {sub && (
        <div
          style={{
            marginTop: 18,
            fontFamily: theme.fonts.mono,
            fontSize: 28,
            letterSpacing: 6,
            color: theme.colors.text,
            textShadow: "0 2px 14px rgba(0,0,0,0.9)",
            opacity: interpolate(frame - delay, [10, 28], [0, 1], { ...clamp, easing: theme.ease.out }),
          }}
        >
          {sub}
        </div>
      )}
    </div>
  );
};

/** word-by-word caption, chunked to ≤ maxWords */
export const Caption: React.FC<{ text: string; start: number; durSec: number; maxWords?: number; end: number }> = ({
  text,
  start,
  durSec,
  maxWords = 6,
  end,
}) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const words = text.split(/\s+/).filter(Boolean);
  // chunking
  const chunks: number[][] = [];
  let cur: number[] = [];
  words.forEach((wd, i) => {
    cur.push(i);
    const sentenceEnd = /[.?!…]$/.test(wd);
    if (cur.length >= maxWords || (sentenceEnd && cur.length >= 2) || i === words.length - 1) {
      chunks.push(cur);
      cur = [];
    }
  });
  const total = words.reduce((a, b) => a + b.length + 1, 0);
  let acc = 0;
  const at = words.map((wd) => {
    const t = start + (acc / total) * durSec * fps;
    acc += wd.length + 1;
    return t;
  });
  const chunkIdx = Math.max(
    0,
    chunks.findIndex((c, ci) => {
      const next = chunks[ci + 1];
      return frame >= at[c[0]] - 3 && (!next || frame < at[next[0]] - 3);
    }),
  );
  if (frame < at[0] - 4) return null;
  const outO = interpolate(frame, [end - 8, end], [1, 0], { ...clamp, easing: theme.ease.in });
  const chunk = chunks[chunkIdx];
  return (
    <div
      style={{
        position: "absolute",
        top: 1290,
        left: 80,
        right: 80,
        display: "flex",
        flexWrap: "wrap",
        justifyContent: "center",
        columnGap: 14,
        rowGap: 6,
        zIndex: 10,
        opacity: outO,
      }}
    >
      {chunk.map((wi) => {
        const sp = spring({ frame: frame - at[wi], fps, config: theme.spring.snappy });
        const lit = frame >= at[wi];
        return (
          <span
            key={wi}
            style={{
              fontFamily: theme.fonts.body,
              fontWeight: 700,
              fontSize: 54,
              lineHeight: 1.2,
              color: lit ? theme.colors.text : "rgba(238,242,245,0.35)",
              opacity: 0.35 + 0.65 * sp,
              transform: `translateY(${(1 - sp) * 10}px) scale(${0.94 + 0.06 * sp})`,
              textShadow: "0 3px 18px rgba(0,0,0,0.95), 0 0 4px rgba(0,0,0,0.9)",
              display: "inline-block",
            }}
          >
            {words[wi]}
          </span>
        );
      })}
    </div>
  );
};

export const fadeIn = (frame: number, n: number) =>
  interpolate(frame, [0, n], [0, 1], { ...clamp, easing: theme.ease.soft });

/* ---------------- procedural surfaces ---------------- */

/** lit procedural relief: fabric, snow drifts, plaster, paper */
export const Relief: React.FC<{
  id: string;
  freq: string;
  octaves?: number;
  scale?: number;
  light?: string;
  azimuth?: number;
  elevation?: number;
  seed?: number;
  w?: number;
  h?: number;
  x?: number;
  y?: number;
  opacity?: number;
  type?: "fractalNoise" | "turbulence";
}> = ({
  id,
  freq,
  octaves = 4,
  scale = 6,
  light = "#cfd8e0",
  azimuth = 225,
  elevation = 40,
  seed = 1,
  w = W,
  h = H,
  x = 0,
  y = 0,
  opacity = 1,
  type = "fractalNoise",
}) => (
  <g opacity={opacity}>
    <defs>
      <filter id={id} x="0" y="0" width="100%" height="100%" filterUnits="userSpaceOnUse">
        <feTurbulence type={type} baseFrequency={freq} numOctaves={octaves} seed={seed} result="t" />
        <feDiffuseLighting in="t" surfaceScale={scale} diffuseConstant={1} lightingColor={light} result="l">
          <feDistantLight azimuth={azimuth} elevation={elevation} />
        </feDiffuseLighting>
      </filter>
    </defs>
    <rect x={x} y={y} width={w} height={h} filter={`url(#${id})`} />
  </g>
);

/** perspective ground. Children are drawn in plane coords (pw × ph), bottom edge = nearest. */
export const GroundPlane: React.FC<{
  horizonY: number;
  tilt?: number;
  pw?: number;
  ph?: number;
  persp?: number;
  children: React.ReactNode;
}> = ({ horizonY, tilt = 76, pw = 3200, ph = 5200, persp = 1100, children }) => (
  <AbsoluteFill style={{ perspective: persp, perspectiveOrigin: `50% ${horizonY}px`, overflow: "hidden" }}>
    <div
      style={{
        position: "absolute",
        left: (W - pw) / 2,
        top: H - ph + 200,
        width: pw,
        height: ph,
        transformOrigin: "50% 100%",
        transform: `rotateX(${tilt}deg)`,
      }}
    >
      <svg width={pw} height={ph}>
        {children}
      </svg>
    </div>
  </AbsoluteFill>
);
