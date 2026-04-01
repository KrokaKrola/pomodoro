import { STAGE_COLORS } from "../lib/types";
import type { Stage } from "../lib/types";

interface StageIndicatorProps {
  currentPomodoro: number;
  completedToday: number;
  stage: Stage;
}

export function StageIndicator({
  currentPomodoro,
  completedToday,
  stage,
}: StageIndicatorProps) {
  const color = STAGE_COLORS[stage];

  return (
    <div className="stage-indicator">
      <div className="dots">
        {[1, 2, 3, 4].map((i) => (
          <span
            key={i}
            className={`dot ${i < currentPomodoro ? "completed" : ""} ${i === currentPomodoro ? "current" : ""}`}
            style={{
              backgroundColor:
                i < currentPomodoro || i === currentPomodoro
                  ? color
                  : undefined,
            }}
          />
        ))}
      </div>
      <span className="completed-count">{completedToday} completed today</span>
    </div>
  );
}
