import React from "react";
import { AbsoluteFill, Sequence, interpolate, useCurrentFrame, useVideoConfig } from "remotion";
import timeline from "./timeline.json";
import { SCENES, GRADES } from "./scenes";
import { Caption, Flicker, Grade, Grain, ReconLabel, Vignette, clamp } from "./lib";
import { theme } from "./theme";

export const CAPTIONS = [
  "Эту палатку разрезали… изнутри.",
  "Январь 1959-го. Десять студентов и выпускников Уральского политехнического уходят в поход.",
  "Цель — гора Отортен. Маршрут высшей на тот момент категории сложности.",
  "Все — опытные лыжники. Руководитель — Игорь Дятлов, 23 года.",
  "28 января Юрий Юдин заболел и повернул назад.",
  "Он ещё не знал, что станет единственным выжившим. Дальше пошли девять.",
  "К 12 февраля группа должна была вернуться в посёлок Вижай. Этот день прошёл в тишине.",
  "Через неделю после срока начались поиски.",
  "26 февраля на склоне горы Холатчахль нашли палатку, наполовину занесённую снегом.",
  "Внутри — обувь. Тёплая одежда. Еда. Всё на месте.",
  "А в скате палатки — разрезы. Экспертиза установит: ткань резали изнутри.",
  "Вниз по склону уходили следы восьми-девяти человек. Некоторые — в одних носках. Или босиком.",
  "Ночью, в мороз, они бросили единственное укрытие. От чего они бежали?",
];

const Fader: React.FC<{ children: React.ReactNode; xf: number; first: boolean }> = ({ children, xf, first }) => {
  const frame = useCurrentFrame();
  const o = first ? 1 : interpolate(frame, [0, xf], [0, 1], { ...clamp, easing: theme.ease.soft });
  return <AbsoluteFill style={{ opacity: o }}>{children}</AbsoluteFill>;
};

export const Main: React.FC = () => {
  const { fps } = useVideoConfig();
  const xf = Math.round(theme.t.crossfade * fps);
  return (
    <AbsoluteFill style={{ background: "#000" }}>
      {timeline.map((s, i) => {
        const Scene = SCENES[i];
        const from = i === 0 ? 0 : s.start - xf;
        const dur = s.end - from;
        return (
          <Sequence key={s.id} from={from} durationInFrames={dur} name={`S${s.id}`}>
            <Fader xf={xf} first={i === 0}>
              <Scene dur={dur} />
              <Grade mode={GRADES[i]} />
              {i !== 12 && <ReconLabel text={i === 2 ? "СХЕМА" : "РЕКОНСТРУКЦИЯ"} />}
            </Fader>
          </Sequence>
        );
      })}
      {timeline.map((s, i) => (
        <Sequence key={`c${s.id}`} from={s.voStart} durationInFrames={s.end - s.voStart} name={`cap${s.id}`}>
          <Caption text={CAPTIONS[i]} start={0} durSec={s.voDur} end={s.end - s.voStart - (i === 12 ? Math.round(1.95 * fps) : 0)} />
        </Sequence>
      ))}
      <Flicker />
      <Grain />
      <Vignette />
    </AbsoluteFill>
  );
};
