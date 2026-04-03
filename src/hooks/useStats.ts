import { useCallback, useEffect, useState } from 'react';
import { listen } from '@tauri-apps/api/event';
import { load } from '@tauri-apps/plugin-store';
import type {
  Stats,
  StageChangedPayload,
  DailyStats,
  SessionEntry,
} from '../lib/types';

const STORE_FILE = 'stats.json';

const DEFAULT_STATS: Stats = {
  totalPomodoros: 0,
  totalFocusMinutes: 0,
  dailyStats: {},
};

function todayKey(): string {
  return new Date().toISOString().slice(0, 10);
}

function computeStreak(dailyStats: Record<string, DailyStats>): number {
  let streak = 0;
  const today = new Date();
  today.setHours(0, 0, 0, 0);

  for (let i = 0; i < 365; i++) {
    const d = new Date(today);
    d.setDate(today.getDate() - i);
    const key = d.toISOString().slice(0, 10);
    const day = dailyStats[key];
    if (day && day.pomodoros > 0) {
      streak++;
    } else {
      break;
    }
  }
  return streak;
}

function addSession(sessions: SessionEntry[], label: string): SessionEntry[] {
  const trimmed = label.trim();
  if (!trimmed) return sessions;
  const existing = sessions.find((s) => s.label === trimmed);
  if (existing) {
    return sessions.map((s) =>
      s.label === trimmed ? { ...s, count: s.count + 1 } : s,
    );
  }
  return [...sessions, { label: trimmed, count: 1 }];
}

export function useStats(taskLabelRef: React.RefObject<string>) {
  const [stats, setStats] = useState<Stats>(DEFAULT_STATS);

  const loadStats = useCallback(async () => {
    const store = await load(STORE_FILE);
    const saved = await store.get<Stats>('stats');
    if (saved) {
      setStats(saved);
    }
  }, []);

  useEffect(() => {
    loadStats();

    const saveStats = (updated: Stats) => {
      load(STORE_FILE).then((store) => {
        store.set('stats', updated);
        store.save();
      });
    };

    const unlisten = listen<StageChangedPayload>('stage-changed', (event) => {
      const { previousStage, skipped, workMins } = event.payload;
      if (previousStage === 'work' && !skipped) {
        const label = taskLabelRef.current ?? '';
        setStats((prev) => {
          const key = todayKey();
          const daily: DailyStats = prev.dailyStats[key] ?? {
            pomodoros: 0,
            focusMinutes: 0,
            sessions: [],
          };
          const updated: Stats = {
            totalPomodoros: prev.totalPomodoros + 1,
            totalFocusMinutes: prev.totalFocusMinutes + workMins,
            dailyStats: {
              ...prev.dailyStats,
              [key]: {
                pomodoros: daily.pomodoros + 1,
                focusMinutes: daily.focusMinutes + workMins,
                sessions: addSession(daily.sessions ?? [], label),
              },
            },
          };
          saveStats(updated);
          return updated;
        });
      }
    });

    const unlistenPartial = listen<number>('partial-work-credited', (event) => {
      const mins = event.payload;
      setStats((prev) => {
        const key = todayKey();
        const daily: DailyStats = prev.dailyStats[key] ?? {
          pomodoros: 0,
          focusMinutes: 0,
          sessions: [],
        };
        const updated: Stats = {
          ...prev,
          totalFocusMinutes: prev.totalFocusMinutes + mins,
          dailyStats: {
            ...prev.dailyStats,
            [key]: {
              ...daily,
              focusMinutes: daily.focusMinutes + mins,
            },
          },
        };
        saveStats(updated);
        return updated;
      });
    });

    return () => {
      unlisten.then((f) => f());
      unlistenPartial.then((f) => f());
    };
  }, [loadStats]);

  const today = stats.dailyStats[todayKey()] ?? {
    pomodoros: 0,
    focusMinutes: 0,
    sessions: [],
  };

  const streak = computeStreak(stats.dailyStats);

  return { stats, today, streak, reload: loadStats };
}
