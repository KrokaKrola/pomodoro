import { useEffect, useRef, useState } from "react";
import { Timer } from "./components/Timer";
import { Controls } from "./components/Controls";
import { StageIndicator } from "./components/StageIndicator";
import { Stats } from "./components/Stats";
import { Settings } from "./components/Settings";
import { ConfirmModal } from "./components/ConfirmModal";
import { useTimer, loadPersistedSession, saveSession } from "./hooks/useTimer";
import { useStats } from "./hooks/useStats";
import { useSettings } from "./hooks/useSettings";
import "./App.css";

type View = "timer" | "stats" | "settings";

function App() {
  const timer = useTimer();
  const [taskLabel, setTaskLabel] = useState("");
  const taskLabelRef = useRef(taskLabel);
  const [taskDraft, setTaskDraft] = useState("");
  const [isEditingTask, setIsEditingTask] = useState(false);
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
  const [showStopConfirm, setShowStopConfirm] = useState(false);
  const [showNoLabelConfirm, setShowNoLabelConfirm] = useState(false);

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

  function commitTaskLabel(value: string) {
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

  function handleTaskEditStart() {
    setTaskDraft(taskLabel);
    setIsEditingTask(true);
  }

  function handleTaskConfirm() {
    commitTaskLabel(taskDraft);
    setIsEditingTask(false);
  }

  function handleTaskCancel() {
    setTaskDraft(taskLabel);
    setIsEditingTask(false);
  }

  function handleTaskClear() {
    setTaskDraft("");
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
              status={timer.status}
              remainingSecs={timer.remainingSecs}
              totalStageSecs={timer.totalStageSecs}
              onAdjustTime={timer.adjustTime}
            />
            <StageIndicator
              currentPomodoro={timer.currentPomodoro}
              completedToday={timer.completedToday}
              stage={timer.stage}
              sessionsPerCycle={settings.cyclesBeforeLongBreak}
            />
            <div className="task-input-wrapper">
              <input
                className={`task-input${isEditingTask ? " task-input--editing" : ""}`}
                type="text"
                placeholder="What are you working on?"
                value={isEditingTask ? taskDraft : taskLabel}
                onChange={(e) => isEditingTask && setTaskDraft(e.target.value)}
                onFocus={() => !isEditingTask && handleTaskEditStart()}
                onBlur={() => isEditingTask && handleTaskConfirm()}
                onKeyDown={(e) => {
                  if (e.key === "Enter") handleTaskConfirm();
                  if (e.key === "Escape") handleTaskCancel();
                }}
                maxLength={60}
                readOnly={!isEditingTask}
              />
              <div className="task-input-actions">
                {!isEditingTask && taskLabel && (
                  <button className="task-action-btn" onClick={handleTaskEditStart} title="Edit">
                    <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                      <path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"/>
                      <path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"/>
                    </svg>
                  </button>
                )}
                {isEditingTask && taskDraft && (
                  <button className="task-action-btn" onMouseDown={(e) => { e.preventDefault(); handleTaskClear(); }} title="Clear">
                    <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
                      <circle cx="12" cy="12" r="10"/>
                      <line x1="15" y1="9" x2="9" y2="15"/>
                      <line x1="9" y1="9" x2="15" y2="15"/>
                    </svg>
                  </button>
                )}
                {isEditingTask && (
                  <>
                    <button className="task-action-btn task-action-btn--confirm" onMouseDown={(e) => { e.preventDefault(); handleTaskConfirm(); }} title="Confirm">
                      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round">
                        <polyline points="20 6 9 17 4 12"/>
                      </svg>
                    </button>
                    <button className="task-action-btn task-action-btn--cancel" onMouseDown={(e) => { e.preventDefault(); handleTaskCancel(); }} title="Cancel">
                      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round">
                        <line x1="18" y1="6" x2="6" y2="18"/>
                        <line x1="6" y1="6" x2="18" y2="18"/>
                      </svg>
                    </button>
                  </>
                )}
              </div>
            </div>
            <Controls
              status={timer.status}
              stage={timer.stage}
              currentPomodoro={timer.currentPomodoro}
              completedToday={timer.completedToday}
              onStart={() => {
                if (settings.requireLabelOnStart && !taskLabel) {
                  setShowNoLabelConfirm(true);
                } else {
                  timer.start();
                }
              }}
              onPause={timer.pause}
              onResume={timer.resume}
              onSkip={timer.skip}
              onReset={() => setShowStopConfirm(true)}
            />
            {showStopConfirm && (
              <ConfirmModal
                message="Stop the current session and reset the timer?"
                onConfirm={() => { timer.reset(); setShowStopConfirm(false); }}
                onCancel={() => setShowStopConfirm(false)}
              />
            )}
            {showNoLabelConfirm && (
              <ConfirmModal
                message="No label set. Start the session anyway?"
                confirmLabel="Start"
                onConfirm={() => { timer.start(); setShowNoLabelConfirm(false); }}
                onCancel={() => setShowNoLabelConfirm(false)}
              />
            )}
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
