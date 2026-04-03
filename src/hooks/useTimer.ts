import { useEffect, useState } from "react";
import { listen } from "@tauri-apps/api/event";
import { load } from "@tauri-apps/plugin-store";
import type { TimerState } from "../lib/types";
import {
  startTimer,
  pauseTimer,
  resumeTimer,
  skipStage,
  resetTimer,
  adjustTime,
  getTimerState,
  restoreTimerState,
} from "../lib/commands";

const DEFAULT_STATE: TimerState = {
  stage: "work",
  status: "idle",
  remainingSecs: 25 * 60,
  currentPomodoro: 1,
  completedToday: 0,
  totalStageSecs: 25 * 60,
};

const SESSION_STORE = "settings.json";
const SESSION_KEY = "timerSession";

interface PersistedSession {
  stage: TimerState["stage"];
  remainingSecs: number;
  currentPomodoro: number;
  completedToday: number;
  totalStageSecs: number;
  taskLabel: string;
}

export async function loadPersistedSession(): Promise<PersistedSession | null> {
  const store = await load(SESSION_STORE);
  return (await store.get<PersistedSession>(SESSION_KEY)) ?? null;
}

export async function saveSession(state: TimerState, taskLabel: string) {
  const store = await load(SESSION_STORE);
  const session: PersistedSession = {
    stage: state.stage,
    remainingSecs: state.remainingSecs,
    currentPomodoro: state.currentPomodoro,
    completedToday: state.completedToday,
    totalStageSecs: state.totalStageSecs,
    taskLabel,
  };
  await store.set(SESSION_KEY, session);
  await store.save();
}

export function useTimer() {
  const [state, setState] = useState<TimerState>(DEFAULT_STATE);

  useEffect(() => {
    getTimerState().then(setState);

    const unlistenTick = listen<TimerState>("timer-tick", (event) => {
      setState(event.payload);
    });

    return () => {
      unlistenTick.then((f) => f());
    };
  }, []);

  return {
    ...state,
    start: () => startTimer().then(setState),
    pause: () => pauseTimer().then(setState),
    resume: () => resumeTimer().then(setState),
    skip: () => skipStage().then(setState),
    reset: () => resetTimer().then(setState),
    adjustTime: (deltaSecs: number) => adjustTime(deltaSecs).then(setState),
    restore: (session: PersistedSession) =>
      restoreTimerState(
        session.stage,
        session.remainingSecs,
        session.currentPomodoro,
        session.completedToday,
        session.totalStageSecs,
      ).then(setState),
  };
}
