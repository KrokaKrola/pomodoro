import type { Status } from "../lib/types";

interface ControlsProps {
  status: Status;
  onStart: () => void;
  onPause: () => void;
  onResume: () => void;
  onSkip: () => void;
  onReset: () => void;
}

export function Controls({
  status,
  onStart,
  onPause,
  onResume,
  onSkip,
  onReset,
}: ControlsProps) {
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
      {(status === "running" || status === "paused") && (
        <button className="btn btn-ghost" onClick={onSkip}>
          Skip
        </button>
      )}
      {(status === "running" || status === "paused") && (
        <button className="btn btn-ghost btn-icon" onClick={onReset} title="Stop session">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor">
            <rect x="4" y="4" width="16" height="16" rx="2" />
          </svg>
        </button>
      )}
    </div>
  );
}
