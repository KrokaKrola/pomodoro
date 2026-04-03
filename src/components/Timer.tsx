import type { Stage, Status } from "../lib/types";
import { STAGE_COLORS, STAGE_LABELS } from "../lib/types";

interface TimerProps {
  stage: Stage;
  status: Status;
  remainingSecs: number;
  totalStageSecs: number;
  onAdjustTime: (deltaSecs: number) => void;
}

export function Timer({ stage, status, remainingSecs, totalStageSecs, onAdjustTime }: TimerProps) {
  const minutes = Math.floor(remainingSecs / 60);
  const seconds = remainingSecs % 60;
  const timeStr = `${String(minutes).padStart(2, "0")}:${String(seconds).padStart(2, "0")}`;

  const radius = 120;
  const circumference = 2 * Math.PI * radius;
  const progress = totalStageSecs > 0 ? remainingSecs / totalStageSecs : 1;
  const offset = circumference * (1 - progress);
  const color = STAGE_COLORS[stage];

  const canIncrease = remainingSecs < totalStageSecs;
  const canDecrease = remainingSecs > 0;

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
        <div className="timer-adjust">
          <button
            className="timer-adjust-btn"
            onClick={() => onAdjustTime(-60)}
            disabled={!canDecrease || status === "idle"}
            title="Decrease 1 minute"
          >
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round">
              <line x1="5" y1="12" x2="19" y2="12" />
            </svg>
          </button>
          <button
            className="timer-adjust-btn"
            onClick={() => onAdjustTime(60)}
            disabled={!canIncrease || status === "idle"}
            title="Increase 1 minute"
          >
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round">
              <line x1="12" y1="5" x2="12" y2="19" />
              <line x1="5" y1="12" x2="19" y2="12" />
            </svg>
          </button>
        </div>
        <span className="timer-time">{timeStr}</span>
        <span className="timer-label" style={{ color }}>
          {STAGE_LABELS[stage]}
        </span>
      </div>
    </div>
  );
}
