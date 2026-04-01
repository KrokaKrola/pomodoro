import { useEffect, useRef, useState } from "react";
import { Timer } from "./components/Timer";
import { Controls } from "./components/Controls";
import { StageIndicator } from "./components/StageIndicator";
import { Stats } from "./components/Stats";
import { Settings } from "./components/Settings";
import { useTimer, loadPersistedSession, saveSession } from "./hooks/useTimer";
import { useStats } from "./hooks/useStats";
import { useSettings } from "./hooks/useSettings";
import "./App.css";

type View = "timer" | "stats" | "settings";

function App() {
  const timer = useTimer();
  const [taskLabel, setTaskLabel] = useState("");
  const taskLabelRef = useRef(taskLabel);
  const { stats, today, streak } = useStats(taskLabelRef);
  const [view, setView] = useState<View>("timer");

  // Restore persisted session after settings have been applied to avoid race
  function restoreSession() {
    loadPersistedSession().then((session) => {
      if (!session) return;
      timer.restore(session);
      setTaskLabel(session.taskLabel);
      taskLabelRef.current = session.taskLabel;
    });
  }

  const { settings, updateSettings } = useSettings(restoreSession);

  // Persist on meaningful state changes (not every tick)
  useEffect(() => {
    saveSession(
      {
        stage: timer.stage,
        status: timer.status,
        remainingSecs: timer.remainingSecs,
        currentPomodoro: timer.currentPomodoro,
        completedToday: timer.completedToday,
        totalStageSecs: timer.totalStageSecs,
      },
      taskLabelRef.current,
    );
  }, [timer.stage, timer.status, timer.currentPomodoro, timer.completedToday]);

  const timerRef = useRef(timer);
  timerRef.current = timer;
  // Periodic save every 60s to capture remainingSecs mid-session
  useEffect(() => {
    const id = setInterval(() => {
      const t = timerRef.current;
      saveSession(
        {
          stage: t.stage,
          status: t.status,
          remainingSecs: t.remainingSecs,
          currentPomodoro: t.currentPomodoro,
          completedToday: t.completedToday,
          totalStageSecs: t.totalStageSecs,
        },
        taskLabelRef.current,
      );
    }, 60_000);
    return () => clearInterval(id);
  }, []);

  useEffect(() => {
    function handleVisibilityChange() {
      if (document.visibilityState === "hidden") {
        const t = timerRef.current;
        saveSession(
          {
            stage: t.stage,
            status: t.status,
            remainingSecs: t.remainingSecs,
            currentPomodoro: t.currentPomodoro,
            completedToday: t.completedToday,
            totalStageSecs: t.totalStageSecs,
          },
          taskLabelRef.current,
        );
      }
    }
    document.addEventListener("visibilitychange", handleVisibilityChange);
    return () => document.removeEventListener("visibilitychange", handleVisibilityChange);
  }, []);

  function handleTaskLabelChange(value: string) {
    setTaskLabel(value);
    taskLabelRef.current = value;
    saveSession(
      {
        stage: timer.stage,
        status: timer.status,
        remainingSecs: timer.remainingSecs,
        currentPomodoro: timer.currentPomodoro,
        completedToday: timer.completedToday,
        totalStageSecs: timer.totalStageSecs,
      },
      value,
    );
  }

  return (
    <div className="app">
      <div className="nav-wrap">
        <nav className="nav">
          <button
            className={`nav-btn ${view === "timer" ? "active" : ""}`}
            onClick={() => setView("timer")}
          >
            Timer
          </button>
          <button
            className={`nav-btn ${view === "stats" ? "active" : ""}`}
            onClick={() => setView("stats")}
          >
            Stats
          </button>
          <button
            className={`nav-btn ${view === "settings" ? "active" : ""}`}
            onClick={() => setView("settings")}
          >
            Settings
          </button>
        </nav>
      </div>

      <div className="view-content">
        {view === "timer" && (
          <>
            <Timer
              stage={timer.stage}
              remainingSecs={timer.remainingSecs}
              totalStageSecs={timer.totalStageSecs}
            />
            <StageIndicator
              currentPomodoro={timer.currentPomodoro}
              completedToday={timer.completedToday}
              stage={timer.stage}
              sessionsPerCycle={settings.cyclesBeforeLongBreak}
            />
            <input
              className="task-input"
              type="text"
              placeholder="What are you working on?"
              value={taskLabel}
              onChange={(e) => handleTaskLabelChange(e.target.value)}
              maxLength={60}
            />
            <Controls
              status={timer.status}
              onStart={timer.start}
              onPause={timer.pause}
              onResume={timer.resume}
              onSkip={timer.skip}
              onReset={timer.reset}
            />
          </>
        )}

        {view === "stats" && <Stats today={today} stats={stats} streak={streak} />}

        {view === "settings" && (
          <Settings settings={settings} onUpdate={updateSettings} />
        )}
      </div>
    </div>
  );
}

export default App;
