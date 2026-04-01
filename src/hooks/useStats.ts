import { useCallback, useEffect, useState } from "react";
import { listen } from "@tauri-apps/api/event";
import { load } from "@tauri-apps/plugin-store";
import type { Stats, StageChangedPayload, DailyStats } from "../lib/types";

const STORE_FILE = "stats.json";

const DEFAULT_STATS: Stats = {
  totalPomodoros: 0,
  totalFocusMinutes: 0,
  dailyStats: {},
};

function todayKey(): string {
  return new Date().toISOString().slice(0, 10);
}

export function useStats() {
  const [stats, setStats] = useState<Stats>(DEFAULT_STATS);

  const loadStats = useCallback(async () => {
    const store = await load(STORE_FILE);
    const saved = await store.get<Stats>("stats");
    if (saved) {
      setStats(saved);
    }
  }, []);

  useEffect(() => {
    loadStats();

    const unlisten = listen<StageChangedPayload>("stage-changed", (event) => {
      const { previousStage } = event.payload;
      if (previousStage === "work") {
        setStats((prev) => {
          const key = todayKey();
          const daily: DailyStats = prev.dailyStats[key] ?? {
            pomodoros: 0,
            focusMinutes: 0,
          };
          const updated: Stats = {
            totalPomodoros: prev.totalPomodoros + 1,
            totalFocusMinutes: prev.totalFocusMinutes + 25,
            dailyStats: {
              ...prev.dailyStats,
              [key]: {
                pomodoros: daily.pomodoros + 1,
                focusMinutes: daily.focusMinutes + 25,
              },
            },
          };
          // fire-and-forget save
          load(STORE_FILE).then((store) => {
            store.set("stats", updated);
            store.save();
          });
          return updated;
        });
      }
    });

    return () => {
      unlisten.then((f) => f());
    };
  }, [loadStats]);

  const today = stats.dailyStats[todayKey()] ?? {
    pomodoros: 0,
    focusMinutes: 0,
  };

  return { stats, today, reload: loadStats };
}
