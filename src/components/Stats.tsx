import { useState } from "react";
import type { DailyStats, Stats as StatsType } from "../lib/types";

interface StatsProps {
  today: DailyStats;
  stats: StatsType;
  streak: number;
}

function getMonthGrid(year: number, month: number): (string | null)[][] {
  // Returns weeks (arrays of 7 day keys or null for padding)
  const firstDay = new Date(year, month, 1);
  const lastDay = new Date(year, month + 1, 0);
  const startPad = firstDay.getDay(); // 0=Sun

  const days: (string | null)[] = [];
  for (let i = 0; i < startPad; i++) days.push(null);
  for (let d = 1; d <= lastDay.getDate(); d++) {
    const key = `${year}-${String(month + 1).padStart(2, "0")}-${String(d).padStart(2, "0")}`;
    days.push(key);
  }
  // pad to full weeks
  while (days.length % 7 !== 0) days.push(null);

  const weeks: (string | null)[][] = [];
  for (let i = 0; i < days.length; i += 7) {
    weeks.push(days.slice(i, i + 7));
  }
  return weeks;
}

function heatColor(pomodoros: number): string {
  if (pomodoros === 0) return "var(--heat-0)";
  if (pomodoros <= 2) return "var(--heat-1)";
  if (pomodoros <= 4) return "var(--heat-2)";
  if (pomodoros <= 7) return "var(--heat-3)";
  return "var(--heat-4)";
}

const MONTH_NAMES = ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"];
const DAY_LABELS = ["S","M","T","W","T","F","S"];

export function Stats({ today, stats, streak }: StatsProps) {
  const now = new Date();
  const [viewYear, setViewYear] = useState(now.getFullYear());
  const [viewMonth, setViewMonth] = useState(now.getMonth());

  const hasPrev = Object.keys(stats.dailyStats).some((k) => {
    const d = new Date(k);
    return d.getFullYear() < viewYear || (d.getFullYear() === viewYear && d.getMonth() < viewMonth);
  });

  const isCurrentMonth = viewYear === now.getFullYear() && viewMonth === now.getMonth();

  function prevMonth() {
    if (viewMonth === 0) { setViewYear(y => y - 1); setViewMonth(11); }
    else setViewMonth(m => m - 1);
  }

  function nextMonth() {
    if (viewMonth === 11) { setViewYear(y => y + 1); setViewMonth(0); }
    else setViewMonth(m => m + 1);
  }

  const weeks = getMonthGrid(viewYear, viewMonth);
  const todayKey = now.toISOString().slice(0, 10);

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
        <div className="stat">
          <span className="stat-value">{streak}</span>
          <span className="stat-label">Day streak</span>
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

      <div className="heatmap-section">
        <div className="heatmap-header">
          <button
            className="heatmap-nav"
            onClick={prevMonth}
            disabled={!hasPrev}
            aria-label="Previous month"
          >‹</button>
          <span className="heatmap-month-label">
            {MONTH_NAMES[viewMonth]} {viewYear}
          </span>
          <button
            className="heatmap-nav"
            onClick={nextMonth}
            disabled={isCurrentMonth}
            aria-label="Next month"
          >›</button>
        </div>

        <div className="heatmap-grid">
          {DAY_LABELS.map((l, i) => (
            <span key={`label-${i}`} className="heatmap-day-label">{l}</span>
          ))}
          {weeks.flat().map((key, i) => {
            if (!key) return <div key={`empty-${i}`} className="heatmap-cell heatmap-cell--empty" />;
            const day = stats.dailyStats[key];
            const pomodoros = day?.pomodoros ?? 0;
            const sessions = day?.sessions ?? [];
            const isToday = key === todayKey;

            const focusMinutes = day?.focusMinutes ?? 0;
            const totalHours = focusMinutes / 60;
            const minsPerPomodoro = pomodoros > 0 ? focusMinutes / pomodoros : 0;
            const tooltipLines = [
              `${key}: ${pomodoros} pomodoro${pomodoros !== 1 ? "s" : ""} · ${totalHours.toFixed(1)}h`,
              ...sessions.map((s) => {
                const sessionHours = (s.count * minsPerPomodoro) / 60;
                return `${s.label} ×${s.count} · ${sessionHours.toFixed(1)}h`;
              }),
            ];

            return (
              <div
                key={key}
                className={`heatmap-cell${isToday ? " heatmap-cell--today" : ""}${pomodoros > 0 ? " heatmap-cell--has-data" : ""}`}
                style={{ background: heatColor(pomodoros) }}
              >
                {pomodoros > 0 && (
                  <span className="heatmap-cell-num">{pomodoros}</span>
                )}
                {pomodoros > 0 && (
                  <div className="heatmap-tooltip">
                    {tooltipLines.map((line, li) => (
                      <span key={li}>{line}</span>
                    ))}
                  </div>
                )}
              </div>
            );
          })}
        </div>

        <div className="heatmap-legend">
          <span className="heatmap-legend-label">Less</span>
          {[0,1,2,3,4].map(i => (
            <div
              key={i}
              className="heatmap-legend-cell"
              style={{ background: heatColor([0,1,3,5,8][i]) }}
            />
          ))}
          <span className="heatmap-legend-label">More</span>
        </div>
      </div>
    </div>
  );
}
