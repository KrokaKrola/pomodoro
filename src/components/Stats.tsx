import type { DailyStats, Stats as StatsType } from "../lib/types";

interface StatsProps {
  today: DailyStats;
  stats: StatsType;
}

export function Stats({ today, stats }: StatsProps) {
  return (
    <div className="stats">
      <div className="stat-row">
        <div className="stat">
          <span className="stat-value">{today.pomodoros}</span>
          <span className="stat-label">Today</span>
        </div>
        <div className="stat">
          <span className="stat-value">{today.focusMinutes}m</span>
          <span className="stat-label">Focus today</span>
        </div>
      </div>
      <div className="stat-row">
        <div className="stat">
          <span className="stat-value">{stats.totalPomodoros}</span>
          <span className="stat-label">Total</span>
        </div>
        <div className="stat">
          <span className="stat-value">
            {Math.round(stats.totalFocusMinutes / 60)}h
          </span>
          <span className="stat-label">All time</span>
        </div>
      </div>
    </div>
  );
}
