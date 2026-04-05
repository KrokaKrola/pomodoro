import type { Stage, Status } from "../lib/types";

interface ControlsProps {
  status: Status;
  stage: Stage;
  currentPomodoro: number;
  completedToday: number;
  onStart: () => void;
  onPause: () => void;
  onResume: () => void;
  onSkip: () => void;
  onReset: () => void;
}

export function Controls({
  status,
  stage,
  currentPomodoro,
  completedToday,
  onStart,
  onPause,
  onResume,
  onSkip,
  onReset,
}: ControlsProps) {
  const isInitialState =
    status === "idle" && stage === "work" && currentPomodoro === 1 && completedToday === 0;
  const showSessionButtons = !isInitialState;
  const isIdleBreak = status === "idle" && (stage === "shortBreak" || stage === "longBreak");

  return (
    <div className="controls">
      {status === "idle" && (
        <button className="btn btn-primary" onClick={onStart}>
          Start
        </button>
      )}
      {status === "running" && (
        <button className="btn btn-secondary" onClick={onPause}>
          Pause
        </button>
      )}
      {status === "paused" && (
        <button className="btn btn-primary" onClick={onResume}>
          Resume
        </button>
      )}
      {(showSessionButtons || isIdleBreak) && (
        <button className="btn btn-ghost btn-icon" onClick={onSkip} title="Skip">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="currentColor">
            <polygon points="5,4 15,12 5,20" />
            <rect x="17" y="4" width="3" height="16" rx="1" />
          </svg>
        </button>
      )}
      {(showSessionButtons || isIdleBreak) && (
        <button className="btn btn-ghost btn-icon" onClick={onReset} title="Stop session">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor">
            <rect x="4" y="4" width="16" height="16" rx="2" />
          </svg>
        </button>
      )}
    </div>
  );
}
