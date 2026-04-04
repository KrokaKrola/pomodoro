import { useCallback, useEffect, useState } from "react";
import { load } from "@tauri-apps/plugin-store";
import { enable, disable, isEnabled } from "@tauri-apps/plugin-autostart";
import { updatePreferences, updateTimerSettings } from "../lib/commands";

export interface Settings {
  soundEnabled: boolean;
  dndEnabled: boolean;
  autostartEnabled: boolean;
  autoStartNext: boolean;
  notificationsEnabled: boolean;
  requireLabelOnStart: boolean;
  workMins: number;
  shortBreakMins: number;
  longBreakMins: number;
  cyclesBeforeLongBreak: number;
}

const STORE_FILE = "settings.json";

const DEFAULT_SETTINGS: Settings = {
  soundEnabled: true,
  dndEnabled: true,
  autostartEnabled: false,
  autoStartNext: false,
  notificationsEnabled: true,
  requireLabelOnStart: false,
  workMins: 25,
  shortBreakMins: 5,
  longBreakMins: 15,
  cyclesBeforeLongBreak: 4,
};

export function useSettings(onTimerSettingsApplied?: () => void) {
  const [settings, setSettings] = useState<Settings>(DEFAULT_SETTINGS);

  useEffect(() => {
    (async () => {
      const store = await load(STORE_FILE);
      const saved = await store.get<Settings>("settings");
      if (saved) {
        const merged = { ...DEFAULT_SETTINGS, ...saved };
        setSettings(merged);
        updatePreferences(merged.soundEnabled, merged.dndEnabled, merged.autoStartNext, merged.notificationsEnabled);
        await updateTimerSettings(
          merged.workMins,
          merged.shortBreakMins,
          merged.longBreakMins,
          merged.cyclesBeforeLongBreak,
        );
        onTimerSettingsApplied?.();
      }
      const autostart = await isEnabled();
      setSettings((s) => ({ ...s, autostartEnabled: autostart }));
    })();
  }, []);

  const updateSettings = useCallback(async (patch: Partial<Settings>) => {
    setSettings((prev) => {
      const next = { ...prev, ...patch };
      load(STORE_FILE).then((store) => {
        store.set("settings", next);
        store.save();
      });
      updatePreferences(next.soundEnabled, next.dndEnabled, next.autoStartNext, next.notificationsEnabled);
      if (
        patch.workMins !== undefined ||
        patch.shortBreakMins !== undefined ||
        patch.longBreakMins !== undefined ||
        patch.cyclesBeforeLongBreak !== undefined
      ) {
        updateTimerSettings(
          next.workMins,
          next.shortBreakMins,
          next.longBreakMins,
          next.cyclesBeforeLongBreak,
        ).then(() => onTimerSettingsApplied?.());
      }
      return next;
    });

    if (patch.autostartEnabled !== undefined) {
      if (patch.autostartEnabled) {
        await enable();
      } else {
        await disable();
      }
    }
  }, []);

  return { settings, updateSettings };
}
