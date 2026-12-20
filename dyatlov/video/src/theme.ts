import { Easing } from "remotion";
import { staticFile } from "remotion";
import { loadFont } from "@remotion/fonts";

const faces: [string, string, string][] = [
  ["Doc Display", "oswald", "400"],
  ["Doc Display", "oswald", "600"],
  ["Doc Body", "inter", "500"],
  ["Doc Body", "inter", "700"],
  ["Doc Mono", "ibm-plex-mono", "400"],
  ["Doc Mono", "ibm-plex-mono", "500"],
];
for (const [family, file, weight] of faces) {
  for (const sub of ["cyrillic", "latin"]) {
    loadFont({ family, url: staticFile(`fonts/${file}-${sub}-${weight}-normal.woff2`), weight });
  }
}
const oswald = { fontFamily: "Doc Display" };
const inter = { fontFamily: "Doc Body" };
const mono = { fontFamily: "Doc Mono" };

export const theme = {
  size: { w: 1080, h: 1920 },
  colors: {
    night: "#04070b",
    deep: "#0b1219",
    slate: "#1c2630",
    steel: "#6f8396",
    snow: "#d6dfe7",
    snowShade: "#9fb0bf",
    canvas: "#39404a",
    paper: "#cdbf9f",
    ink: "#3b3328",
    warm: "#e7b676",
    text: "#eef2f5",
    textDim: "#9ba8b4",
    hero: "#d24a32", // only one element per frame
    silhouette: "#0d1217",
  },
  fonts: {
    display: oswald.fontFamily,
    body: inter.fontFamily,
    mono: mono.fontFamily,
  },
  ease: {
    out: Easing.bezier(0.16, 1, 0.3, 1),
    inOut: Easing.bezier(0.83, 0, 0.17, 1),
    soft: Easing.bezier(0.45, 0, 0.55, 1),
    in: Easing.bezier(0.7, 0, 0.84, 0),
  },
  spring: {
    snappy: { damping: 14, stiffness: 160, mass: 0.6 },
    smooth: { damping: 20, stiffness: 90, mass: 1 },
  },
  // seconds
  t: {
    crossfade: 0.27,
    titleIn: 0.6,
    exit: 0.33,
  },
} as const;
