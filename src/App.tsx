import { useState } from "react";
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
  const { stats, today } = useStats();
  const { settings, updateSettings } = useSettings();
  const [view, setView] = useState<View>("timer");

  return (
    <div className="app">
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

      {view === "stats" && <Stats today={today} stats={stats} />}

      {view === "settings" && (
        <Settings settings={settings} onUpdate={updateSettings} />
      )}
    </div>
  );
}

export default App;
