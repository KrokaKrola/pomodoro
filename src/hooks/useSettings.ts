import { useCallback, useEffect, useState } from "react";
import { load } from "@tauri-apps/plugin-store";
import { enable, disable, isEnabled } from "@tauri-apps/plugin-autostart";
import { updatePreferences } from "../lib/commands";

export interface Settings {
  soundEnabled: boolean;
  dndEnabled: boolean;
  autostartEnabled: boolean;
}

const STORE_FILE = "settings.json";

const DEFAULT_SETTINGS: Settings = {
  soundEnabled: true,
  dndEnabled: true,
  autostartEnabled: false,
};

export function useSettings() {
  const [settings, setSettings] = useState<Settings>(DEFAULT_SETTINGS);

  useEffect(() => {
    (async () => {
      const store = await load(STORE_FILE);
      const saved = await store.get<Settings>("settings");
      if (saved) {
        setSettings(saved);
        updatePreferences(saved.soundEnabled, saved.dndEnabled);
      }
      const autostart = await isEnabled();
      setSettings((s) => ({ ...s, autostartEnabled: autostart }));
    })();
  }, []);

  const updateSettings = useCallback(async (patch: Partial<Settings>) => {
    setSettings((prev) => {
      const next = { ...prev, ...patch };
      // Persist to store
      load(STORE_FILE).then((store) => {
        store.set("settings", next);
        store.save();
      });
      // Sync to Rust backend
      updatePreferences(next.soundEnabled, next.dndEnabled);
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
