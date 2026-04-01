export type Stage = "work" | "shortBreak" | "longBreak";
export type Status = "idle" | "running" | "paused";

export interface TimerState {
  stage: Stage;
  status: Status;
  remainingSecs: number;
  currentPomodoro: number;
  completedToday: number;
  totalStageSecs: number;
}

export interface StageChangedPayload {
  newStage: Stage;
  previousStage: Stage;
  completedPomodoros: number;
  currentPomodoro: number;
}

export interface DailyStats {
  pomodoros: number;
  focusMinutes: number;
}

export interface Stats {
  totalPomodoros: number;
  totalFocusMinutes: number;
  dailyStats: Record<string, DailyStats>;
}

export const STAGE_LABELS: Record<Stage, string> = {
  work: "Focus",
  shortBreak: "Short Break",
  longBreak: "Long Break",
};

export const STAGE_COLORS: Record<Stage, string> = {
  work: "#e74c3c",
  shortBreak: "#27ae60",
  longBreak: "#3498db",
};
