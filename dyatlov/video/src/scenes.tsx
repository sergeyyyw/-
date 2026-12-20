import React from "react";
import { AbsoluteFill, interpolate, random, spring, useCurrentFrame, useVideoConfig } from "remotion";
import { getLength, getPointAtLength } from "@remotion/paths";
import { theme } from "./theme";
import {
  Camera,
  Fog,
  GroundPlane,
  H,
  Relief,
  Snow,
  Spruce,
  Title,
  W,
  Walker,
  clamp,
  ridge,
  wobble,
} from "./lib";

type P = { dur: number };
const C = theme.colors;

const Svg: React.FC<{ children: React.ReactNode; style?: React.CSSProperties }> = ({ children, style }) => (
  <svg width={W} height={H} viewBox={`0 0 ${W} ${H}`} style={{ position: "absolute", inset: 0, ...style }}>
    {children}
  </svg>
);

/* jagged slit path between two points */
const slitPath = (x1: number, y1: number, x2: number, y2: number, width: number, seed: number) => {
  const n = 26;
  const L: string[] = [];
  const R: string[] = [];
  const dx = x2 - x1;
  const dy = y2 - y1;
  const len = Math.hypot(dx, dy);
  const nx = -dy / len;
  const ny = dx / len;
  for (let i = 0; i <= n; i++) {
    const t = i / n;
    const open = Math.sin(Math.PI * t) ** 0.7 * width;
    const j1 = (random(`a${seed}${i}`) - 0.5) * 9;
    const j2 = (random(`b${seed}${i}`) - 0.5) * 9;
    const bx = x1 + dx * t + 10 * wobble(t * 6, seed);
    const by = y1 + dy * t;
    L.push(`${(bx + nx * (open + j1)).toFixed(1)},${(by + ny * (open + j1)).toFixed(1)}`);
    R.push(`${(bx - nx * (open + j2)).toFixed(1)},${(by - ny * (open + j2)).toFixed(1)}`);
  }
  return { d: `M${L.join(" L")} L${R.reverse().join(" L")} Z`, nx, ny };
};

const Threads: React.FC<{ x1: number; y1: number; x2: number; y2: number; seed: number; width: number }> = ({
  x1,
  y1,
  x2,
  y2,
  seed,
  width,
}) => {
  const dx = x2 - x1;
  const dy = y2 - y1;
  const len = Math.hypot(dx, dy);
  const nx = -dy / len;
  const ny = dx / len;
  return (
    <g stroke="#8c97a2" strokeWidth={1.6} opacity={0.75} strokeLinecap="round">
      {new Array(60).fill(0).map((_, i) => {
        const t = 0.04 + 0.92 * random(`t${seed}${i}`);
        const side = random(`s${seed}${i}`) > 0.5 ? 1 : -1;
        const open = Math.sin(Math.PI * t) ** 0.7 * width;
        const bx = x1 + dx * t + 10 * wobble(t * 6, seed);
        const by = y1 + dy * t;
        const l = 6 + 16 * random(`l${seed}${i}`);
        const sx = bx + side * nx * open;
        const sy = by + side * ny * open;
        return <line key={i} x1={sx} y1={sy} x2={sx - side * nx * l + (random(`q${i}`) - 0.5) * 8} y2={sy - side * ny * l + 4} />;
      })}
    </g>
  );
};

const CanvasCloth: React.FC<{ id: string; light?: string; freq?: string }> = ({ id, light = "#56616c", freq = "0.004 0.016" }) => (
  <>
    <rect width={W} height={H} fill="#1d2329" />
    <Relief id={`${id}a`} freq={freq} octaves={4} scale={14} light={light} elevation={32} seed={3} />
    <g style={{ mixBlendMode: "multiply" }}>
      <Relief id={`${id}b`} freq="0.9 0.06" octaves={1} scale={2} light="#c9cfd5" elevation={60} seed={9} opacity={0.6} />
    </g>
  </>
);

/* ============ 1. hook: slit in the tent ============ */
export const S1: React.FC<P> = ({ dur }) => {
  const frame = useCurrentFrame();
  const p = interpolate(frame, [0, 34], [0, 1], { ...clamp, easing: theme.ease.inOut });
  const lx = 180 + (560 - 180) * p + 14 * wobble(frame * 0.2, 2);
  const ly = 560 + (930 - 560) * p + 12 * wobble(frame * 0.17, 5);
  const flick = 1 - 0.08 * random(`f${frame}`);
  const slit = slitPath(470, 640, 640, 1240, 34, 1);
  const breath = interpolate(frame % 60, [0, 18, 60], [0, 0.45, 0], clamp);
  return (
    <AbsoluteFill style={{ background: C.night }}>
      <Camera dur={dur} from={1.04} to={1.12} shake={2.2}>
        <Svg>
          <CanvasCloth id="c1" />
          {/* snow crust on fabric */}
          <path d={ridge(1590, 60, 4, 20, 0.01)} transform="scale(1,-1) translate(0,-1920)" fill="#cfd9e1" opacity={0.85} />
          <path d={slit.d} fill="#020304" />
          <path d={slit.d} fill="none" stroke="#7d8893" strokeWidth={2} opacity={0.6} />
          <Threads x1={470} y1={640} x2={640} y2={1240} seed={1} width={34} />
          {/* frost glints */}
          {new Array(90).fill(0).map((_, i) => (
            <circle
              key={i}
              cx={random(`gx${i}`) * W}
              cy={random(`gy${i}`) * H}
              r={1 + random(`gr${i}`) * 1.8}
              fill="#fff"
              opacity={0.3 + 0.7 * Math.abs(Math.sin(frame * 0.3 + i))}
            />
          ))}
        </Svg>
      </Camera>
      {/* flashlight */}
      <AbsoluteFill
        style={{
          background: `radial-gradient(circle at ${lx}px ${ly}px, rgba(255,240,215,0.10) 0px, rgba(0,0,0,0.0) 120px, rgba(0,0,0,0.55) 300px, rgba(0,0,0,0.97) 560px)`,
          opacity: flick,
        }}
      />
      <AbsoluteFill
        style={{
          background: `radial-gradient(ellipse 600px 300px at 540px 1820px, rgba(220,230,240,${breath}) 0%, transparent 70%)`,
          filter: "blur(30px)",
        }}
      />
      <Title text="Разрезана изнутри" hero="изнутри" dur={dur} delay={24} />
    </AbsoluteFill>
  );
};

/* ============ 2. Sverdlovsk platform, b/w archive look ============ */
const Steam: React.FC<{ x: number; y: number }> = ({ x, y }) => {
  const frame = useCurrentFrame();
  return (
    <g filter="url(#steamBlur)">
      {new Array(18).fill(0).map((_, i) => {
        const life = ((frame * 1.2 + i * 14) % 250) / 250;
        const r = 40 + life * 260;
        return (
          <circle
            key={i}
            cx={x + life * 380 + 40 * Math.sin(i)}
            cy={y - life * 700 - 30 * Math.cos(i * 2)}
            r={r}
            fill="#e6e6e6"
            opacity={(1 - life) * 0.35}
          />
        );
      })}
    </g>
  );
};

export const S2: React.FC<P> = ({ dur }) => {
  const frame = useCurrentFrame();
  const people = [
    { x: 300, y: 1640, s: 2.3, sk: true },
    { x: 560, y: 1580, s: 2.0, sk: false },
    { x: 780, y: 1690, s: 2.5, sk: true },
    { x: 650, y: 1380, s: 1.2, sk: true },
    { x: 470, y: 1350, s: 1.05, sk: false },
    { x: 840, y: 1330, s: 0.95, sk: true },
  ];
  return (
    <AbsoluteFill style={{ background: "#777", filter: "grayscale(1) contrast(1.12) brightness(0.95)" }}>
      <Camera dur={dur} from={1.02} to={1.1} panX={-30} shake={1.2}>
        <Svg>
          <defs>
            <linearGradient id="sky2" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#6c7176" />
              <stop offset="0.6" stopColor="#b9bcbe" />
            </linearGradient>
            <filter id="steamBlur">
              <feGaussianBlur stdDeviation="28" />
            </filter>
            <filter id="b2">
              <feGaussianBlur stdDeviation="1.4" />
            </filter>
          </defs>
          <rect width={W} height={H} fill="url(#sky2)" />
          {/* station canopy & columns */}
          <path d="M520,700 L1180,520 L1180,600 L560,760 Z" fill="#3a3d40" />
          {[640, 800, 960, 1110].map((x, i) => (
            <rect key={x} x={x} y={740 - i * 45} width={16} height={560 + i * 80} fill="#2e3134" />
          ))}
          {/* locomotive */}
          <g fill="#1a1c1e">
            <rect x={-60} y={880} width={470} height={330} rx={20} />
            <rect x={230} y={790} width={70} height={110} />
            <rect x={-60} y={830} width={200} height={70} />
            {[20, 140, 260, 360].map((x) => (
              <circle key={x} cx={x} cy={1240} r={58} />
            ))}
          </g>
          <rect x={20} y={930} width={70} height={60} fill="#55595d" />
          <Steam x={265} y={790} />
          {/* platform */}
          <path d="M-100,1920 L520,1180 L700,1180 L1300,1920 Z" fill="#a9acae" />
          <g style={{ mixBlendMode: "multiply" }}>
            <Relief id="r2" freq="0.004 0.02" scale={5} light="#e4e4e4" y={1180} h={740} seed={5} />
          </g>
          <path d="M-100,1920 L520,1180" stroke="#555" strokeWidth={6} />
          {/* people from behind */}
          <g filter="url(#b2)">
            {people.map((p, i) => (
              <g key={i}>
                {p.sk && (
                  <line
                    x1={p.x - 70 * p.s}
                    y1={p.y - 250 * p.s}
                    x2={p.x + 40 * p.s}
                    y2={p.y - 90 * p.s}
                    stroke="#2a2a2a"
                    strokeWidth={5 * p.s}
                    strokeLinecap="round"
                  />
                )}
                <Walker x={p.x} y={p.y} s={p.s} phase={0.3 * Math.sin(frame * 0.05 + i)} poles={false} fill="#141618" />
              </g>
            ))}
          </g>
          {/* film scratches */}
          {new Array(3).fill(0).map((_, i) => {
            const on = random(`sc${frame}${i}`) > 0.6;
            return on ? (
              <line key={i} x1={random(`sx${frame}${i}`) * W} y1={0} x2={random(`sx${frame}${i}`) * W + 6} y2={H} stroke="#ddd" strokeWidth={1.5} opacity={0.35} />
            ) : null;
          })}
        </Svg>
        <Snow count={120} speed={2.4} wind={0.6} seed="s2" opacity={0.7} />
      </Camera>
      <Title text="Свердловск" sub="ЯНВАРЬ 1959" dur={dur} delay={8} />
    </AbsoluteFill>
  );
};

/* ============ 3. map of the route ============ */
const contour = (cx: number, cy: number, r: number, seed: number) => {
  let d = "";
  for (let a = 0; a <= 64; a++) {
    const t = (a / 64) * Math.PI * 2;
    const rr = r * (1 + 0.22 * wobble(t * 1.6, seed) + 0.07 * wobble(t * 5, seed + 2));
    d += `${a === 0 ? "M" : "L"}${(cx + Math.cos(t) * rr * 1.25).toFixed(1)},${(cy + Math.sin(t) * rr).toFixed(1)} `;
  }
  return d + "Z";
};
const ROUTE = "M230,1540 C300,1420 260,1300 360,1210 C450,1130 430,1010 520,930 C600,860 560,760 650,700 C720,650 740,600 760,560";

export const S3: React.FC<P> = ({ dur }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const len = getLength(ROUTE);
  const p = interpolate(frame, [8, dur - 10], [0, 1], { ...clamp, easing: theme.ease.inOut });
  const tip = getPointAtLength(ROUTE, len * Math.max(0.001, p)) ?? { x: 230, y: 1540 };
  const peaks = [
    { x: 760, y: 540, n: 8, s: 3 },
    { x: 600, y: 760, n: 6, s: 5 },
    { x: 860, y: 900, n: 5, s: 8 },
    { x: 330, y: 760, n: 5, s: 11 },
    { x: 790, y: 1260, n: 4, s: 13 },
  ];
  const label = (t: string, x: number, y: number, size = 34, delay = 0) => (
    <text
      x={x}
      y={y}
      fontFamily={theme.fonts.mono}
      fontSize={size}
      fill={C.ink}
      opacity={interpolate(frame, [delay, delay + 12], [0, 0.9], { ...clamp, easing: theme.ease.out })}
    >
      {t}
    </text>
  );
  const pin = spring({ frame: frame - (dur - 26), fps, config: theme.spring.snappy });
  return (
    <AbsoluteFill style={{ background: "#1a140c" }}>
      <Camera dur={dur} from={1.05} to={1.16} panY={-40} originY="40%" shake={0.8}>
        <Svg>
          <rect width={W} height={H} fill={C.paper} />
          <g style={{ mixBlendMode: "multiply" }}>
            <Relief id="r3" freq="0.012" octaves={5} scale={2.4} light="#efe6d2" elevation={55} seed={2} />
          </g>
          <line x1={540} y1={0} x2={540} y2={H} stroke="#7a6a50" strokeWidth={2} opacity={0.35} />
          <line x1={0} y1={980} x2={W} y2={980} stroke="#7a6a50" strokeWidth={2} opacity={0.35} />
          {/* rivers */}
          <path d="M120,1700 C260,1560 180,1400 300,1300 C420,1190 380,1080 470,1000 C560,920 520,820 600,760" stroke="#5c6f7c" strokeWidth={4} fill="none" opacity={0.6} />
          <path d="M470,1000 C380,930 300,940 200,860" stroke="#5c6f7c" strokeWidth={3} fill="none" opacity={0.5} />
          {/* contours */}
          <g fill="none" stroke="#8a6a44" strokeWidth={1.8} opacity={0.6}>
            {peaks.flatMap((pk) =>
              new Array(pk.n).fill(0).map((_, i) => <path key={`${pk.s}-${i}`} d={contour(pk.x, pk.y, 18 + i * 22, pk.s + i * 0.15)} />),
            )}
          </g>
          {/* grid */}
          <g stroke="#8a7a60" strokeWidth={1} opacity={0.25}>
            {[180, 360, 720, 900].map((x) => (
              <line key={x} x1={x} y1={0} x2={x} y2={H} />
            ))}
          </g>
          {label("СЕВЕРНЫЙ УРАЛ", 560, 1760, 40, 0)}
          {label("р. Лозьва", 150, 1100, 30, 6)}
          {label("Вижай", 150, 1600, 36, 4)}
          <circle cx={230} cy={1540} r={10} fill={C.ink} />
          {/* pencil route */}
          <path
            d={ROUTE}
            stroke="#2b2b2e"
            strokeWidth={6}
            fill="none"
            strokeLinecap="round"
            strokeDasharray={`${len * p} ${len}`}
            opacity={0.85}
          />
          {/* pencil tip */}
          <g transform={`translate(${tip.x},${tip.y}) rotate(-35)`}>
            <path d="M0,0 L18,-60 L36,-54 Z" fill="#c9a56b" />
            <path d="M18,-60 L36,-54 L120,-330 L102,-336 Z" fill="#4a4136" />
          </g>
          <g transform={`translate(760,560) scale(${pin})`}>
            <path d="M-16,-16 L16,16 M16,-16 L-16,16" stroke={C.hero} strokeWidth={7} strokeLinecap="round" />
          </g>
          {label("г. Отортен", 520, 470, 40, 30)}
        </Svg>
      </Camera>
      <AbsoluteFill style={{ background: "radial-gradient(ellipse 70% 50% at 60% 45%, rgba(255,200,120,0.18), rgba(0,0,0,0.55) 100%)" }} />
      <Title text="Цель: гора Отортен" dur={dur} delay={10} size={70} />
    </AbsoluteFill>
  );
};

/* ============ 4. taiga wide, column of skiers ============ */
const Forest: React.FC<{ base: number; count: number; hMin: number; hMax: number; seed: string; fill?: string; x0?: number; x1?: number; snow?: boolean }> = ({
  base,
  count,
  hMin,
  hMax,
  seed,
  fill,
  x0 = -60,
  x1 = W + 60,
  snow = true,
}) => (
  <g>
    {new Array(count).fill(0).map((_, i) => {
      const x = x0 + ((x1 - x0) * (i + random(`${seed}x${i}`) * 0.8)) / count;
      const h = hMin + (hMax - hMin) * random(`${seed}h${i}`);
      return <Spruce key={i} x={x} base={base + random(`${seed}b${i}`) * 30} h={h} seed={i} fill={fill} snow={snow} />;
    })}
  </g>
);

export const S4: React.FC<P> = ({ dur }) => {
  const frame = useCurrentFrame();
  return (
    <AbsoluteFill style={{ background: "#9aa6b0" }}>
      <Camera dur={dur} from={1.0} to={1.08} panX={-40} shake={1.4}>
        <Svg>
          <defs>
            <linearGradient id="sky4" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#6d7a86" />
              <stop offset="1" stopColor="#b8c3cb" />
            </linearGradient>
          </defs>
          <rect width={W} height={H} fill="url(#sky4)" />
          <path d={ridge(760, 70, 2)} fill="#7f8c97" />
          <Forest base={880} count={30} hMin={60} hMax={110} seed="f4a" fill="#3a444d" />
          <rect y={880} width={W} height={H} fill="#d3dce3" />
          <g style={{ mixBlendMode: "multiply" }}>
            <Relief id="r4" freq="0.0025 0.009" scale={9} light="#e8eef2" y={880} h={1040} seed={7} />
          </g>
          <Forest base={1020} count={22} hMin={140} hMax={230} seed="f4b" />
          {/* trail */}
          <path d="M-40,1800 C300,1600 420,1400 660,1250 C780,1170 880,1120 1000,1080" stroke="#a9b6c1" strokeWidth={10} fill="none" />
          {new Array(10).fill(0).map((_, i) => {
            const t = Math.min(1, 0.12 + i * 0.075 + frame * 0.0016);
            const x = -40 + 1040 * t;
            const y = 1800 - 720 * t ** 0.8;
            const s = 0.42 - t * 0.2;
            return <Walker key={i} x={x} y={y} s={s} phase={frame * 0.22 + i * 1.3} />;
          })}
          <Forest base={1980} count={4} hMin={480} hMax={620} seed="f4c" x0={-260} x1={1300} />
        </Svg>
        <Fog opacity={0.55} y={0.45} />
        <Snow count={110} speed={2.6} wind={1.1} seed="s4" />
      </Camera>
      <Title text="Руководитель — Игорь Дятлов" sub="23 ГОДА" dur={dur} delay={14} size={70} />
    </AbsoluteFill>
  );
};

/* ============ 5. Yudin turns back ============ */
export const S5: React.FC<P> = ({ dur }) => {
  const frame = useCurrentFrame();
  const turn = interpolate(frame, [dur * 0.55, dur], [0, 1], { ...clamp, easing: theme.ease.inOut });
  return (
    <AbsoluteFill style={{ background: "#a9b4bd" }}>
      <Camera dur={dur} from={1.06} to={1.0} shake={1.2}>
        <Svg>
          <defs>
            <linearGradient id="sky5" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#7c8893" />
              <stop offset="1" stopColor="#c7d0d7" />
            </linearGradient>
            <filter id="b5">
              <feGaussianBlur stdDeviation="2" />
            </filter>
          </defs>
          <rect width={W} height={H} fill="url(#sky5)" />
          <Forest base={1060} count={26} hMin={160} hMax={300} seed="f5" fill="#2a333b" />
          <rect y={1050} width={W} height={H} fill="#d8e0e6" />
          <g style={{ mixBlendMode: "multiply" }}>
            <Relief id="r5" freq="0.003 0.012" scale={8} light="#edf1f4" y={1050} h={870} seed={4} />
          </g>
          {/* departing group */}
          {new Array(9).fill(0).map((_, i) => {
            const t = frame / dur;
            const x = 520 + i * 26 + t * 60;
            const y = 1085 - t * 18 - i * 2;
            return <Walker key={i} x={x} y={y} s={0.2} phase={frame * 0.25 + i} fill="#1a2128" />;
          })}
          <path d="M540,1920 C560,1500 600,1250 640,1080" stroke="#b5c1cb" strokeWidth={14} fill="none" opacity={0.8} />
          {/* foreground figure */}
          <g filter="url(#b5)">
            <Walker x={430 - turn * 120} y={1980} s={3.3 - turn * 0.15} phase={0.2 * turn} />
          </g>
        </Svg>
        <Fog opacity={0.65} y={0.55} speed={0.4} seed={2} />
        <Snow count={130} speed={2.2} wind={0.9} seed="s5" />
      </Camera>
      <Title text="28 января" dur={dur} delay={8} />
    </AbsoluteFill>
  );
};

/* ============ 6. empty ski track into fog, 10 → 9 ============ */
export const S6: React.FC<P> = ({ dur }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const swap = Math.round(dur * 0.62);
  const ten = interpolate(frame, [6, 18, swap - 6, swap], [0, 0.9, 0.9, 0], clamp);
  const nine = spring({ frame: frame - swap, fps, config: theme.spring.smooth });
  return (
    <AbsoluteFill style={{ background: "#b9c3cb" }}>
      <Camera dur={dur} from={1.0} to={1.12} originY="40%" shake={1}>
        <Svg>
          <defs>
            <linearGradient id="sky6" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#8995a0" />
              <stop offset="1" stopColor="#d0d8de" />
            </linearGradient>
          </defs>
          <rect width={W} height={H} fill="url(#sky6)" />
          <Forest base={760} count={14} hMin={120} hMax={200} seed="f6a" fill="#7d8994" x0={-60} x1={420} />
          <Forest base={760} count={14} hMin={120} hMax={200} seed="f6b" fill="#7d8994" x0={660} x1={1140} />
        </Svg>
        <GroundPlane horizonY={760} tilt={80} pw={9000}>
          <rect width={9000} height={5200} fill="#d6dee5" />
          <Relief id="r6" freq="0.002 0.004" scale={10} light="#e9eef2" w={9000} h={5200} seed={3} />
          {[4440, 4560].map((x) => (
            <g key={x}>
              <rect x={x - 22} y={0} width={44} height={5200} fill="#9fb0bf" opacity={0.75} />
              <rect x={x - 22} y={0} width={10} height={5200} fill="#7f92a4" opacity={0.6} />
            </g>
          ))}
        </GroundPlane>
        <Svg>
          <Forest base={1300} count={3} hMin={620} hMax={760} seed="f6c" x0={-300} x1={200} fill="#3d4750" />
          <Forest base={1300} count={3} hMin={620} hMax={760} seed="f6d" x0={900} x1={1400} fill="#3d4750" />
        </Svg>
        <Fog opacity={0.8} y={0.4} speed={0.5} seed={1} />
        <Snow count={90} speed={1.8} wind={0.6} seed="s6" />
      </Camera>
      <div style={{ position: "absolute", top: 300, width: W, textAlign: "center", fontFamily: theme.fonts.display, fontWeight: 600, color: C.text, textShadow: "0 6px 40px rgba(0,0,0,0.6)" }}>
        <div style={{ position: "absolute", width: W, fontSize: 300, opacity: ten, color: C.textDim }}>10</div>
        <div style={{ position: "absolute", width: W, fontSize: 300, opacity: nine, transform: `translateY(${(1 - nine) * 30}px) scale(${0.92 + 0.08 * nine})` }}>9</div>
      </div>
    </AbsoluteFill>
  );
};

/* ============ 7. post office, calendar 12 February ============ */
export const S7: React.FC<P> = ({ dur }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const sec = Math.floor(frame / fps);
  const tick = spring({ frame: frame - sec * fps, fps, config: { damping: 9, stiffness: 300, mass: 0.4 } });
  const secAngle = (sec + tick) * 6 + 120;
  return (
    <AbsoluteFill style={{ background: "#120e0a" }}>
      <Camera dur={dur} from={1.0} to={1.08} panX={30} shake={0.9}>
        <Svg>
          <rect width={W} height={H} fill="#3d342b" />
          <g style={{ mixBlendMode: "multiply" }}>
            <Relief id="r7" freq="0.006" octaves={5} scale={3} light="#cfc2ae" elevation={50} seed={6} />
          </g>
          {/* window */}
          <rect x={-40} y={330} width={300} height={560} fill="#a9b8c4" opacity={0.85} />
          <path d="M110,330 L110,890 M-40,610 L260,610" stroke="#2a221b" strokeWidth={18} />
          {/* calendar */}
          <g transform="translate(470,700) rotate(1.5)">
            <rect x={6} y={10} width={380} height={500} fill="#000" opacity={0.35} />
            <rect width={380} height={500} fill="#e6dccb" />
            <rect width={380} height={60} fill="#7d2a20" />
            <text x={190} y={42} textAnchor="middle" fontFamily={theme.fonts.mono} fontSize={30} fill="#efe6d6" letterSpacing={6}>
              ФЕВРАЛЬ
            </text>
            <text x={190} y={330} textAnchor="middle" fontFamily={theme.fonts.display} fontWeight={600} fontSize={260} fill="#2a2420">
              12
            </text>
            <text x={190} y={410} textAnchor="middle" fontFamily={theme.fonts.mono} fontSize={32} fill="#4a4038" letterSpacing={4}>
              ЧЕТВЕРГ
            </text>
            <text x={190} y={465} textAnchor="middle" fontFamily={theme.fonts.mono} fontSize={28} fill="#6a6058">
              1959
            </text>
          </g>
          {/* wall clock */}
          <g transform="translate(860,450)">
            <circle r={120} fill="#d8cfbf" stroke="#2b231c" strokeWidth={14} />
            {new Array(12).fill(0).map((_, i) => (
              <line key={i} x1={0} y1={-96} x2={0} y2={-80} stroke="#2b231c" strokeWidth={5} transform={`rotate(${i * 30})`} />
            ))}
            <line x1={0} y1={0} x2={0} y2={-60} stroke="#2b231c" strokeWidth={8} transform="rotate(300)" strokeLinecap="round" />
            <line x1={0} y1={0} x2={0} y2={-88} stroke="#2b231c" strokeWidth={5} transform="rotate(70)" strokeLinecap="round" />
            <line x1={0} y1={16} x2={0} y2={-92} stroke="#7d2a20" strokeWidth={2.5} transform={`rotate(${secAngle})`} />
            <circle r={7} fill="#2b231c" />
          </g>
          {/* counter */}
          <rect x={-20} y={1480} width={W + 40} height={460} fill="#1c1611" />
          <rect x={-20} y={1480} width={W + 40} height={16} fill="#4b3c2c" />
          {/* telegraph apparatus silhouette */}
          <g fill="#0e0b08">
            <rect x={160} y={1380} width={420} height={110} rx={8} />
            <circle cx={260} cy={1350} r={46} />
            <rect x={420} y={1330} width={30} height={60} />
            <rect x={600} y={1430} width={180} height={60} rx={6} />
          </g>
        </Svg>
        {/* window light beam + dust */}
        <AbsoluteFill style={{ background: "linear-gradient(115deg, rgba(200,220,235,0.22) 0%, rgba(200,220,235,0.08) 30%, transparent 55%)", mixBlendMode: "screen" }} />
        <Svg>
          {new Array(50).fill(0).map((_, i) => {
            const x = (random(`dx${i}`) * 700 + frame * 0.4 * (random(`dv${i}`) - 0.3)) % 800;
            const y = 500 + random(`dy${i}`) * 900 + 20 * Math.sin(frame * 0.03 + i);
            return <circle key={i} cx={x} cy={y} r={1.5 + random(`dr${i}`) * 2} fill="#f4e7d0" opacity={0.5 * Math.abs(Math.sin(frame * 0.05 + i))} />;
          })}
        </Svg>
      </Camera>
      <Title text="Срок: 12 февраля" dur={dur} delay={8} top={1560} size={66} />
    </AbsoluteFill>
  );
};

/* ============ 8. search party, handheld ============ */
export const S8: React.FC<P> = ({ dur }) => {
  const frame = useCurrentFrame();
  return (
    <AbsoluteFill style={{ background: "#c3ccd3" }}>
      <Camera dur={dur} from={1.08} to={1.14} shake={7}>
        <Svg>
          <defs>
            <linearGradient id="sky8" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#8995a0" />
              <stop offset="1" stopColor="#d8dfe4" />
            </linearGradient>
          </defs>
          <rect width={W} height={H} fill="url(#sky8)" />
          <path d="M-60,1500 L1140,700 L1140,1980 L-60,1980 Z" fill="#dfe5ea" />
          <g style={{ mixBlendMode: "multiply" }}>
            <Relief id="r8" freq="0.004 0.01" scale={10} light="#eef2f5" seed={8} />
          </g>
          <path d="M-60,1500 L1140,700" stroke="#f4f7f9" strokeWidth={6} opacity={0.7} />
          {[0, 1, 2, 3].map((i) => {
            const t = 0.15 + i * 0.2 + frame * 0.0012;
            const x = -60 + 1200 * t;
            const y = 1500 - 800 * t + 60 + i * 12;
            return <Walker key={i} x={x} y={y} s={1.15 - i * 0.18} phase={frame * 0.16 + i * 2} hat="fur" />;
          })}
        </Svg>
        <Fog opacity={0.6} y={0.35} speed={2.2} />
        <Snow count={220} speed={4} wind={9} size={2.5} seed="s8" />
      </Camera>
      <Title text="Поиски" sub="ФЕВРАЛЬ 1959" dur={dur} delay={8} />
    </AbsoluteFill>
  );
};

/* ============ 9. the slope, tent far away ============ */
export const S9: React.FC<P> = ({ dur }) => {
  const frame = useCurrentFrame();
  return (
    <AbsoluteFill style={{ background: "#b3bec7" }}>
      <Camera dur={dur} from={1.0} to={1.38} originY="58%" panX={-20} shake={0.7}>
        <Svg>
          <defs>
            <linearGradient id="sky9" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#5f6d79" />
              <stop offset="1" stopColor="#c4ced6" />
            </linearGradient>
            <filter id="b9">
              <feGaussianBlur stdDeviation="16" />
            </filter>
          </defs>
          <rect width={W} height={H} fill="url(#sky9)" />
          <path d={ridge(820, 120, 6, 20, 0.003)} fill="#5d6a76" />
          <path d={ridge(1000, 35, 9, 20, 0.0015)} fill="#c5cfd7" />
          <g style={{ mixBlendMode: "multiply" }}>
            <Relief id="r9" freq="0.002 0.006" scale={14} light="#eef2f5" y={1000} h={920} seed={12} />
          </g>
          {/* rocks */}
          {[
            [200, 1400, 40],
            [880, 1500, 30],
            [340, 1700, 55],
          ].map(([x, y, r], i) => (
            <ellipse key={i} cx={x} cy={y} rx={r} ry={r * 0.45} fill="#4a535c" opacity={0.7} />
          ))}
          {/* tent */}
          <g transform="translate(640,1110)">
            <path d="M-46,0 L-30,-30 L36,-30 L50,0 Z" fill="#2a3036" />
            <path d="M-56,4 C-30,-26 20,-18 60,4 Z" fill="#e8edf1" />
          </g>
          {/* spindrift */}
          <g filter="url(#b9)">
            {new Array(10).fill(0).map((_, i) => {
              const x = ((frame * (12 + i) + i * 300) % 1800) - 500;
              return <ellipse key={i} cx={x} cy={960 + i * 85} rx={320} ry={10} fill="#f6f8fa" opacity={0.3} />;
            })}
          </g>
        </Svg>
        <Snow count={70} speed={1.5} wind={5} seed="s9" opacity={0.6} />
      </Camera>
      <Title text="26 февраля" sub="СКЛОН ГОРЫ ХОЛАТЧАХЛЬ" dur={dur} delay={8} />
    </AbsoluteFill>
  );
};

/* ============ 10. inside the tent ============ */
const Boot: React.FC<{ x: number; y: number; s?: number; r?: number }> = ({ x, y, s = 1, r = 0 }) => (
  <g transform={`translate(${x},${y}) rotate(${r}) scale(${s})`}>
    <path d="M0,0 L0,-150 C0,-165 50,-165 52,-150 L56,-40 C100,-30 140,-20 150,0 C150,14 0,14 0,0 Z" fill="#43372c" />
    <path d="M6,-140 L46,-140" stroke="#4b3c30" strokeWidth={4} />
    <path d="M56,-40 C100,-30 140,-20 150,0" stroke="#e6edf2" strokeWidth={3} fill="none" opacity={0.4} />
  </g>
);

export const S10: React.FC<P> = ({ dur }) => (
  <AbsoluteFill style={{ background: "#0b0e11" }}>
    <Camera dur={dur} from={1.04} to={1.1} panX={-50} shake={2}>
      <Svg>
        <defs>
          <clipPath id="tentL">
            <path d="M-100,1500 L540,420 L540,1500 Z" />
          </clipPath>
          <clipPath id="tentR">
            <path d="M540,420 L1180,1500 L540,1500 Z" />
          </clipPath>
        </defs>
        <rect width={W} height={H} fill="#11161b" />
        <g clipPath="url(#tentL)">
          <CanvasCloth id="c10l" light="#4f5965" freq="0.005 0.012" />
        </g>
        <g clipPath="url(#tentR)">
          <CanvasCloth id="c10r" light="#3c4550" freq="0.006 0.01" />
        </g>
        <line x1={540} y1={420} x2={540} y2={1500} stroke="#0a0d10" strokeWidth={8} />
        {/* floor */}
        <rect y={1480} width={W} height={460} fill="#1e252c" />
        <g style={{ mixBlendMode: "screen" }}>
          <Relief id="r10" freq="0.01 0.03" scale={4} light="#3a4651" y={1480} h={460} seed={2} />
        </g>
        {/* boots */}
        <Boot x={110} y={1760} s={0.85} />
        <Boot x={240} y={1770} s={0.85} r={-4} />
        <Boot x={560} y={1760} s={0.8} r={3} />
        <Boot x={690} y={1772} s={0.85} />
        <Boot x={860} y={1800} s={0.8} r={-82} />
        <path d="M60,1880 C140,1840 420,1840 520,1890 L520,1940 L60,1940 Z" fill="#262019" />
        {/* mug */}
        <g transform="translate(470,1700)">
          <rect x={-30} y={-70} width={60} height={70} rx={6} fill="#5a6168" />
          <path d="M30,-55 C55,-55 55,-20 30,-20" stroke="#5a6168" strokeWidth={9} fill="none" />
        </g>
        {/* frost */}
        {new Array(70).fill(0).map((_, i) => (
          <circle key={i} cx={random(`f10x${i}`) * W} cy={400 + random(`f10y${i}`) * 1500} r={1.2} fill="#fff" opacity={0.6} />
        ))}
      </Svg>
      <AbsoluteFill style={{ background: "radial-gradient(ellipse 60% 40% at 50% 38%, rgba(190,205,220,0.20), transparent 70%)", mixBlendMode: "screen" }} />
    </Camera>
    <Title text="Обувь осталась внутри" dur={dur} delay={10} size={70} />
  </AbsoluteFill>
);

/* ============ 11. macro on the cuts ============ */
export const S11: React.FC<P> = ({ dur }) => {
  const frame = useCurrentFrame();
  const cuts = [
    [300, 500, 420, 1300, 22, 2],
    [560, 560, 640, 1150, 16, 3],
    [760, 640, 820, 1000, 10, 4],
  ];
  const lightX = interpolate(frame, [0, dur], [-200, 300], { ...clamp, easing: theme.ease.soft });
  return (
    <AbsoluteFill style={{ background: C.night }}>
      <Camera dur={dur} from={1.12} to={1.04} shake={1.4}>
        <Svg>
          <CanvasCloth id="c11" light="#6a7581" freq="0.003 0.01" />
          {cuts.map(([x1, y1, x2, y2, w, s]) => {
            const sl = slitPath(x1, y1, x2, y2, w, s);
            return (
              <g key={s}>
                <path d={sl.d} fill="#020304" />
                <path d={sl.d} fill="none" stroke="#9aa5b0" strokeWidth={1.5} opacity={0.5} />
                <Threads x1={x1} y1={y1} x2={x2} y2={y2} seed={s} width={w} />
              </g>
            );
          })}
        </Svg>
      </Camera>
      <AbsoluteFill
        style={{
          background: `linear-gradient(100deg, rgba(0,0,0,0.85) ${lightX}px, rgba(0,0,0,0.1) ${lightX + 500}px, rgba(0,0,0,0.75) ${lightX + 1100}px)`,
        }}
      />
      <Title text="Экспертиза: изнутри" hero="изнутри" dur={dur} delay={10} size={72} />
    </AbsoluteFill>
  );
};

/* ============ 12. footprints downhill ============ */
const Print: React.FC<{ x: number; y: number; s: number; r: number; sock?: boolean }> = ({ x, y, s, r, sock }) => (
  <g transform={`translate(${x},${y}) rotate(${r}) scale(${s})`}>
    {sock ? (
      <>
        <path d="M-26,40 C-34,0 -30,-50 -12,-70 C4,-84 26,-74 28,-50 C30,-20 24,10 22,40 C18,64 -20,66 -26,40 Z" fill="#7d90a3" />
        {[-14, -2, 9, 18].map((tx, i) => (
          <ellipse key={i} cx={tx} cy={-86 + i * 3} rx={6 - i * 0.6} ry={8 - i} fill="#7d90a3" />
        ))}
        <path d="M-26,40 C-34,0 -30,-50 -12,-70" stroke="#eef2f5" strokeWidth={4} fill="none" opacity={0.7} />
      </>
    ) : (
      <>
        <ellipse cx={0} cy={0} rx={26} ry={64} fill="#8a9cae" />
        <ellipse cx={-4} cy={-4} rx={22} ry={58} fill="none" stroke="#eef2f5" strokeWidth={3} opacity={0.55} />
      </>
    )}
  </g>
);

export const S12: React.FC<P> = ({ dur }) => {
  const tracks = [4140, 4320, 4500, 4680, 4860];
  return (
    <AbsoluteFill style={{ background: "#4d5d6d" }}>
      <Camera dur={dur} from={1.0} to={1.1} originY="35%" shake={1.2}>
        <Svg>
          <defs>
            <linearGradient id="sky12" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#25313d" />
              <stop offset="1" stopColor="#6c7f92" />
            </linearGradient>
          </defs>
          <rect width={W} height={H} fill="url(#sky12)" />
          <Forest base={640} count={40} hMin={30} hMax={60} seed="f12" fill="#131a21" snow={false} />
        </Svg>
        <GroundPlane horizonY={640} tilt={79} persp={1000} pw={9000}>
          <rect width={9000} height={5200} fill="#b4c2cf" />
          <Relief id="r12" freq="0.0025 0.006" scale={10} light="#c9d5df" w={9000} h={5200} seed={14} />
          {tracks.map((tx, ti) =>
            new Array(22).fill(0).map((_, i) => {
              const y = 5000 - i * 230 - ti * 60;
              const side = i % 2 === 0 ? -26 : 26;
              const isSock = ti === 2 && i < 3;
              return (
                <Print
                  key={`${ti}-${i}`}
                  x={tx + side + 18 * wobble(i * 0.4, ti)}
                  y={y}
                  s={isSock ? 1.5 : 1.25}
                  r={180 + 6 * wobble(i, ti)}
                  sock={isSock}
                />
              );
            }),
          )}
        </GroundPlane>
        <Snow count={60} speed={1.2} wind={2} seed="s12" opacity={0.5} />
      </Camera>
      <AbsoluteFill style={{ background: "linear-gradient(180deg, rgba(10,20,35,0.35), transparent 40%, rgba(10,20,35,0.3))" }} />
      <Title text="Некоторые — без обуви" dur={dur} delay={10} size={70} />
    </AbsoluteFill>
  );
};

/* ============ 13. night, push-in into the dark, end card ============ */
export const S13: React.FC<P> = ({ dur }) => {
  const frame = useCurrentFrame();
  const { fps } = useVideoConfig();
  const cardAt = dur - Math.round(1.9 * fps);
  const dark = interpolate(frame, [cardAt - 18, cardAt], [0, 1], { ...clamp, easing: theme.ease.inOut });
  const card = spring({ frame: frame - cardAt, fps, config: theme.spring.smooth });
  const sub = spring({ frame: frame - cardAt - 12, fps, config: theme.spring.smooth });
  return (
    <AbsoluteFill style={{ background: "#000" }}>
      <Camera dur={dur} from={1.0} to={1.3} originY="62%" shake={0.8}>
        <Svg>
          <defs>
            <radialGradient id="moon" cx="0.7" cy="0.15" r="0.6">
              <stop offset="0" stopColor="#3a4f66" />
              <stop offset="1" stopColor="#05080d" />
            </radialGradient>
          </defs>
          <rect width={W} height={H} fill="url(#moon)" />
          <circle cx={780} cy={300} r={22} fill="#c9d6e2" opacity={0.55} />
          <path d={ridge(900, 60, 3, 20, 0.003)} fill="#1b2633" />
          <g style={{ mixBlendMode: "multiply" }}>
            <Relief id="r13" freq="0.002 0.007" scale={12} light="#5d7389" y={860} h={1060} seed={21} />
          </g>
          <Forest base={1240} count={34} hMin={70} hMax={130} seed="f13" fill="#020406" snow={false} />
        </Svg>
        <Snow count={80} speed={1.4} wind={1.5} seed="s13" opacity={0.45} />
      </Camera>
      <AbsoluteFill style={{ background: "#000", opacity: dark }} />
      {frame >= cardAt - 2 && (
        <AbsoluteFill style={{ alignItems: "center", justifyContent: "center", flexDirection: "column", zIndex: 10 }}>
          <div
            style={{
              fontFamily: theme.fonts.display,
              fontWeight: 600,
              fontSize: 110,
              letterSpacing: interpolate(card, [0, 1], [24, 8]),
              color: C.text,
              opacity: card,
              transform: `translateY(${(1 - card) * 30}px)`,
            }}
          >
            ПЕРЕВАЛ ДЯТЛОВА
          </div>
          <div style={{ marginTop: 20, fontFamily: theme.fonts.mono, fontSize: 36, letterSpacing: 10, color: C.textDim, opacity: sub, transform: `translateY(${(1 - sub) * 16}px)` }}>
            СЕРИЯ 1 · ПРОДОЛЖЕНИЕ СЛЕДУЕТ
          </div>
        </AbsoluteFill>
      )}
    </AbsoluteFill>
  );
};

export const SCENES = [S1, S2, S3, S4, S5, S6, S7, S8, S9, S10, S11, S12, S13];
export const GRADES: ("cold" | "warm" | "bw" | "night")[] = [
  "night",
  "bw",
  "warm",
  "cold",
  "cold",
  "cold",
  "warm",
  "cold",
  "cold",
  "night",
  "night",
  "night",
  "night",
];
