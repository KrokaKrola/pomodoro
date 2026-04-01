import { invoke } from "@tauri-apps/api/core";
import type { TimerState } from "./types";

export const startTimer = () => invoke<TimerState>("start_timer");
export const pauseTimer = () => invoke<TimerState>("pause_timer");
export const resumeTimer = () => invoke<TimerState>("resume_timer");
export const skipStage = () => invoke<TimerState>("skip_stage");
export const resetTimer = () => invoke<TimerState>("reset_timer");
export const getTimerState = () => invoke<TimerState>("get_timer_state");
export const updatePreferences = (soundEnabled: boolean, dndEnabled: boolean) =>
  invoke("update_preferences", { soundEnabled, dndEnabled });
