import { useEffect, useState } from "react";
import { listen } from "@tauri-apps/api/event";
import type { TimerState, StageChangedPayload } from "../lib/types";
import {
  startTimer,
  pauseTimer,
  resumeTimer,
  skipStage,
  resetTimer,
  getTimerState,
} from "../lib/commands";

const DEFAULT_STATE: TimerState = {
  stage: "work",
  status: "idle",
  remainingSecs: 25 * 60,
  currentPomodoro: 1,
  completedToday: 0,
  totalStageSecs: 25 * 60,
};

export function useTimer() {
  const [state, setState] = useState<TimerState>(DEFAULT_STATE);

  useEffect(() => {
    getTimerState().then(setState);

    const unlistenTick = listen<TimerState>("timer-tick", (event) => {
      setState(event.payload);
    });

    const unlistenStage = listen<StageChangedPayload>(
      "stage-changed",
      () => {}
    );

    return () => {
      unlistenTick.then((f) => f());
      unlistenStage.then((f) => f());
    };
  }, []);

  return {
    ...state,
    refresh: () => getTimerState().then(setState),
    start: () => startTimer().then(setState),
    pause: () => pauseTimer().then(setState),
    resume: () => resumeTimer().then(setState),
    skip: () => skipStage().then(setState),
    reset: () => resetTimer().then(setState),
  };
}
