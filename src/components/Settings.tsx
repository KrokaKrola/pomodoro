import type { Settings as SettingsType } from "../hooks/useSettings";

interface SettingsProps {
  settings: SettingsType;
  onUpdate: (patch: Partial<SettingsType>) => void;
}

export function Settings({ settings, onUpdate }: SettingsProps) {
  return (
    <div className="settings">
      <h3 className="settings-title">Settings</h3>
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
        <span>Launch at login</span>
        <input
          type="checkbox"
          className="toggle"
          checked={settings.autostartEnabled}
          onChange={(e) => onUpdate({ autostartEnabled: e.target.checked })}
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
