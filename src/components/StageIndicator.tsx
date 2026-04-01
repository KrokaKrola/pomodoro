import type { Stage } from "../lib/types";

interface StageIndicatorProps {
  currentPomodoro: number;
  completedToday: number;
  stage: Stage;
  sessionsPerCycle: number;
}

const RED = "#e74c3c";
const GREEN = "#27ae60";

function Dot({ color, opacity, active }: { color: string; opacity: number; active: boolean }) {
  return (
    <span className="cycle-dot-wrap">
      {active && <span className="cycle-dot-indicator" style={{ backgroundColor: color }} />}
      <span className="cycle-dot" style={{ backgroundColor: color, opacity }} />
    </span>
  );
}

export function StageIndicator({
  currentPomodoro,
  stage,
  sessionsPerCycle,
}: StageIndicatorProps) {
  const inBreak = stage === "shortBreak" || stage === "longBreak";
  const inLongBreak = stage === "longBreak";

  return (
    <div className="stage-indicator">
      <div className="cycle-track">
        {Array.from({ length: sessionsPerCycle }, (_, i) => {
          const pomodoroNumber = i + 1;

          // currentPomodoro increments when work ends, so during shortBreak after session N,
          // currentPomodoro = N+1. Work dot N is done, break dot N is active.
          const workDone = pomodoroNumber < currentPomodoro;
          const workActive = pomodoroNumber === currentPomodoro && !inBreak;

          const breakDone = pomodoroNumber < currentPomodoro - 1 || (pomodoroNumber === currentPomodoro - 1 && !inBreak);
          const breakActive = pomodoroNumber === currentPomodoro - 1 && inBreak && !inLongBreak;

          const isLast = i === sessionsPerCycle - 1;

          return (
            <div key={i} className="cycle-unit">
              <Dot color={RED} opacity={workDone || workActive ? 1 : 0.15} active={workActive} />
              {!isLast && (
                <Dot color={GREEN} opacity={breakDone || breakActive ? 1 : 0.15} active={breakActive} />
              )}
            </div>
          );
        })}

        {/* Long break pill */}
        <span className="cycle-pill-wrap">
          {inLongBreak && <span className="cycle-dot-indicator cycle-dot-indicator--pill" style={{ backgroundColor: GREEN }} />}
          <span className="cycle-pill" style={{ backgroundColor: GREEN, opacity: inLongBreak ? 1 : 0.15 }} />
        </span>
      </div>
    </div>
  );
}
