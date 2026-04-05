use serde::{Deserialize, Serialize};
use std::sync::{Arc, Mutex};
use tauri::{AppHandle, Emitter};
use tokio::time::{interval, Duration};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum Stage {
    Work,
    ShortBreak,
    LongBreak,
}

impl Stage {
    pub fn duration_secs(&self) -> u32 {
        match self {
            Stage::Work => 25 * 60,
            Stage::ShortBreak => 5 * 60,
            Stage::LongBreak => 15 * 60,
        }
    }

    pub fn duration_secs_from_prefs(&self, prefs: &AppPreferences) -> u32 {
        match self {
            Stage::Work => prefs.work_mins * 60,
            Stage::ShortBreak => prefs.short_break_mins * 60,
            Stage::LongBreak => prefs.long_break_mins * 60,
        }
    }

    pub fn label(&self) -> &'static str {
        match self {
            Stage::Work => "Focus",
            Stage::ShortBreak => "Short Break",
            Stage::LongBreak => "Long Break",
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum Status {
    Idle,
    Running,
    Paused,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct TimerState {
    pub stage: Stage,
    pub status: Status,
    pub remaining_secs: u32,
    pub current_pomodoro: u8,
    pub completed_today: u32,
    pub total_stage_secs: u32,
    pub next_stage_skipped: bool,
}

impl Default for TimerState {
    fn default() -> Self {
        Self {
            stage: Stage::Work,
            status: Status::Idle,
            remaining_secs: Stage::Work.duration_secs(),
            current_pomodoro: 1,
            completed_today: 0,
            total_stage_secs: Stage::Work.duration_secs(),
            next_stage_skipped: false,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct StageChangedPayload {
    pub new_stage: Stage,
    pub previous_stage: Stage,
    pub completed_pomodoros: u32,
    pub current_pomodoro: u8,
    pub skipped: bool,
    pub work_mins: u32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AppPreferences {
    pub sound_enabled: bool,
    pub dnd_enabled: bool,
    pub work_mins: u32,
    pub short_break_mins: u32,
    pub long_break_mins: u32,
    pub cycles_before_long_break: u8,
    pub auto_start_next: bool,
    pub notifications_enabled: bool,
}

impl Default for AppPreferences {
    fn default() -> Self {
        Self {
            sound_enabled: true,
            dnd_enabled: true,
            work_mins: 25,
            short_break_mins: 5,
            long_break_mins: 15,
            cycles_before_long_break: 4,
            auto_start_next: false,
            notifications_enabled: true,
        }
    }
}

pub type SharedTimerState = Arc<Mutex<TimerState>>;
pub type SharedPreferences = Arc<Mutex<AppPreferences>>;

pub fn format_time(secs: u32) -> String {
    let m = secs / 60;
    let s = secs % 60;
    format!("{:02}:{:02}", m, s)
}

pub fn play_sound(sound: &str) {
    let path = format!("/System/Library/Sounds/{}.aiff", sound);
    std::thread::spawn(move || {
        let _ = std::process::Command::new("afplay").arg(&path).output();
    });
}

pub fn toggle_dnd(enable: bool) {
    std::thread::spawn(move || {
        let shortcut_name = if enable {
            "Enable DND"
        } else {
            "Disable DND"
        };
        let _ = std::process::Command::new("shortcuts")
            .args(["run", shortcut_name])
            .output();
    });
}

pub fn update_tray_title(app: &AppHandle, title: &str) {
    if let Some(tray) = app.tray_by_id("main") {
        let _ = tray.set_icon(None);
        let _ = tray.set_title(Some(title));
    }
}

pub fn clear_tray_title(app: &AppHandle) {
    if let Some(tray) = app.tray_by_id("main") {
        let icon_bytes = include_bytes!("../icons/tray-icon-template.png");
        if let Ok(img) = image::load_from_memory(icon_bytes) {
            let rgba = img.to_rgba8();
            let (w, h) = rgba.dimensions();
            let icon = tauri::image::Image::new_owned(rgba.into_raw(), w, h);
            let _ = tray.set_icon(Some(icon));
            let _ = tray.set_title(Some(""));
            let _ = tray.set_icon_as_template(true);
        }
    }
}

pub fn spawn_timer_loop(app_handle: AppHandle, state: SharedTimerState, prefs: SharedPreferences) {
    tauri::async_runtime::spawn(async move {
        let mut tick = interval(Duration::from_secs(1));
        loop {
            tick.tick().await;

            let mut s = state.lock().unwrap();
            if s.status != Status::Running {
                continue;
            }

            if s.remaining_secs == 0 {
                let previous_stage = s.stage;
                let was_work = s.stage == Stage::Work;
                let skipped = s.next_stage_skipped;
                s.next_stage_skipped = false;
                let p = prefs.lock().unwrap().clone();
                let work_mins = p.work_mins;

                if was_work {
                    if !skipped {
                        s.completed_today += 1;
                    }
                    if p.sound_enabled {
                        play_sound("Hero");
                    }
                    // Always disable DND when work ends (break starts)
                    if p.dnd_enabled {
                        toggle_dnd(false);
                    }

                    if s.current_pomodoro >= p.cycles_before_long_break {
                        s.stage = Stage::LongBreak;
                        s.current_pomodoro = 1;
                    } else {
                        s.stage = Stage::ShortBreak;
                        s.current_pomodoro += 1;
                    }
                } else {
                    if p.sound_enabled {
                        play_sound("Glass");
                    }
                    s.stage = Stage::Work;
                    // Only re-enable DND automatically if auto_start_next is on;
                    // otherwise start_timer will enable it when user clicks Start
                    if p.dnd_enabled && p.auto_start_next {
                        toggle_dnd(true);
                    }
                }

                s.remaining_secs = s.stage.duration_secs_from_prefs(&p);
                s.total_stage_secs = s.stage.duration_secs_from_prefs(&p);

                if !p.auto_start_next {
                    s.status = Status::Idle;
                }

                let going_idle = s.status == Status::Idle;
                let payload = StageChangedPayload {
                    new_stage: s.stage,
                    previous_stage,
                    completed_pomodoros: s.completed_today,
                    current_pomodoro: s.current_pomodoro,
                    skipped,
                    work_mins,
                };

                if p.notifications_enabled {
                    let title = if was_work && !skipped {
                        "Focus session complete!".to_string()
                    } else if was_work {
                        "Focus session skipped".to_string()
                    } else {
                        "Break over — time to focus!".to_string()
                    };
                    let body = format!("Starting {}", s.stage.label());
                    let app_clone = app_handle.clone();
                    std::thread::spawn(move || {
                        use tauri_plugin_notification::NotificationExt;
                        let _ = app_clone.notification()
                            .builder()
                            .title(&title)
                            .body(&body)
                            .show();
                    });
                }

                if going_idle {
                    clear_tray_title(&app_handle);
                } else {
                    update_tray_title(&app_handle, &format_time(s.remaining_secs));
                }
                let _ = app_handle.emit("stage-changed", &payload);
                let _ = app_handle.emit("timer-tick", &*s);
                continue;
            }

            s.remaining_secs -= 1;
            let time_str = format_time(s.remaining_secs);
            update_tray_title(&app_handle, &time_str);
            let state_clone = s.clone();
            drop(s);

            let _ = app_handle.emit("timer-tick", &state_clone);
        }
    });
}
