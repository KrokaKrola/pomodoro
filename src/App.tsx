import { useRef, useState } from "react";
import { Timer } from "./components/Timer";
import { Controls } from "./components/Controls";
import { StageIndicator } from "./components/StageIndicator";
import { Stats } from "./components/Stats";
import { Settings } from "./components/Settings";
import { useTimer } from "./hooks/useTimer";
import { useStats } from "./hooks/useStats";
import { useSettings } from "./hooks/useSettings";
import "./App.css";

type View = "timer" | "stats" | "settings";

function App() {
  const timer = useTimer();
  const [taskLabel, setTaskLabel] = useState("");
  const taskLabelRef = useRef(taskLabel);
  const { stats, today, streak } = useStats(taskLabelRef);
  const { settings, updateSettings } = useSettings(timer.refresh);
  const [view, setView] = useState<View>("timer");

  function handleTaskLabelChange(value: string) {
    setTaskLabel(value);
    taskLabelRef.current = value;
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
