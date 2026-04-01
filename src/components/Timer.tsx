import type { Stage } from "../lib/types";
import { STAGE_COLORS, STAGE_LABELS } from "../lib/types";

interface TimerProps {
  stage: Stage;
  remainingSecs: number;
  totalStageSecs: number;
}

export function Timer({ stage, remainingSecs, totalStageSecs }: TimerProps) {
  const minutes = Math.floor(remainingSecs / 60);
  const seconds = remainingSecs % 60;
  const timeStr = `${String(minutes).padStart(2, "0")}:${String(seconds).padStart(2, "0")}`;

  const radius = 120;
  const circumference = 2 * Math.PI * radius;
  const progress = totalStageSecs > 0 ? remainingSecs / totalStageSecs : 1;
  const offset = circumference * (1 - progress);
  const color = STAGE_COLORS[stage];

  return (
    <div className="timer">
      <svg width="280" height="280" viewBox="0 0 280 280">
        <circle
          cx="140"
          cy="140"
          r={radius}
          fill="none"
          stroke="var(--track-color)"
          strokeWidth="8"
        />
        <circle
          cx="140"
          cy="140"
          r={radius}
          fill="none"
          stroke={color}
          strokeWidth="8"
          strokeLinecap="round"
          strokeDasharray={circumference}
          strokeDashoffset={offset}
          transform="rotate(-90 140 140)"
          style={{ transition: "stroke-dashoffset 0.5s linear" }}
        />
      </svg>
      <div className="timer-text">
        <span className="timer-time">{timeStr}</span>
        <span className="timer-label" style={{ color }}>
          {STAGE_LABELS[stage]}
        </span>
      </div>
    </div>
  );
}
