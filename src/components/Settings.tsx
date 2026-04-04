import type { Settings as SettingsType } from "../hooks/useSettings";

interface SettingsProps {
  settings: SettingsType;
  onUpdate: (patch: Partial<SettingsType>) => void;
}

function NumberInput({
  value,
  min,
  max,
  onChange,
}: {
  value: number;
  min: number;
  max: number;
  onChange: (v: number) => void;
}) {
  return (
    <div className="number-input">
      <button
        className="number-btn"
        onClick={() => onChange(Math.max(min, value - 1))}
        aria-label="Decrease"
      >
        −
      </button>
      <span className="number-value">{value}</span>
      <button
        className="number-btn"
        onClick={() => onChange(Math.min(max, value + 1))}
        aria-label="Increase"
      >
        +
      </button>
    </div>
  );
}

export function Settings({ settings, onUpdate }: SettingsProps) {
  return (
    <div className="settings">
      <h3 className="settings-title">Settings</h3>

      <p className="settings-section-label">Timer</p>

      <div className="setting-row">
        <span>Work, min</span>
        <NumberInput
          value={settings.workMins}
          min={1}
          max={90}
          onChange={(v) => onUpdate({ workMins: v })}
        />
      </div>

      <div className="setting-row">
        <span>Short break, min</span>
        <NumberInput
          value={settings.shortBreakMins}
          min={1}
          max={30}
          onChange={(v) => onUpdate({ shortBreakMins: v })}
        />
      </div>

      <div className="setting-row">
        <span>Long break, min</span>
        <NumberInput
          value={settings.longBreakMins}
          min={1}
          max={60}
          onChange={(v) => onUpdate({ longBreakMins: v })}
        />
      </div>

      <div className="setting-row">
        <span>Work sessions per cycle</span>
        <NumberInput
          value={settings.cyclesBeforeLongBreak}
          min={1}
          max={10}
          onChange={(v) => onUpdate({ cyclesBeforeLongBreak: v })}
        />
      </div>

      <p className="settings-section-label" style={{ marginTop: 20 }}>General</p>

      <label className="toggle-row">
        <span>Sounds</span>
        <input
          type="checkbox"
          className="toggle"
          checked={settings.soundEnabled}
          onChange={(e) => onUpdate({ soundEnabled: e.target.checked })}
        />
      </label>
      <label className="toggle-row">
        <span>Do Not Disturb</span>
        <input
          type="checkbox"
          className="toggle"
          checked={settings.dndEnabled}
          onChange={(e) => onUpdate({ dndEnabled: e.target.checked })}
        />
      </label>
      <label className="toggle-row">
        <span>Auto-start next stage</span>
        <input
          type="checkbox"
          className="toggle"
          checked={settings.autoStartNext}
          onChange={(e) => onUpdate({ autoStartNext: e.target.checked })}
        />
      </label>
      <label className="toggle-row">
        <span>Notifications</span>
        <input
          type="checkbox"
          className="toggle"
          checked={settings.notificationsEnabled}
          onChange={(e) => onUpdate({ notificationsEnabled: e.target.checked })}
        />
      </label>
      <label className="toggle-row">
        <span>Launch at login</span>
        <input
          type="checkbox"
          className="toggle"
          checked={settings.autostartEnabled}
          onChange={(e) => onUpdate({ autostartEnabled: e.target.checked })}
        />
      </label>
      <label className="toggle-row">
        <span>Require label to start</span>
        <input
          type="checkbox"
          className="toggle"
          checked={settings.requireLabelOnStart}
          onChange={(e) => onUpdate({ requireLabelOnStart: e.target.checked })}
        />
      </label>
      {settings.dndEnabled && (
        <p className="settings-hint">
          DND requires macOS Shortcuts named "Enable DND" and "Disable DND".
        </p>
      )}
    </div>
  );
}
