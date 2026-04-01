mod dnd;
mod stats;
mod timer;
mod tray;

use std::sync::{Arc, Mutex};
use tauri::AppHandle;
use timer::{
    format_time, AppPreferences, SharedPreferences, SharedTimerState, Stage, Status, TimerState,
};

#[tauri::command]
fn start_timer(state: tauri::State<'_, SharedTimerState>, prefs: tauri::State<'_, SharedPreferences>, app: AppHandle) -> TimerState {
    let mut s = state.lock().unwrap();
    if s.status == Status::Idle {
        s.status = Status::Running;
        s.stage = Stage::Work;
        s.remaining_secs = Stage::Work.duration_secs();
        s.total_stage_secs = Stage::Work.duration_secs();
        s.current_pomodoro = 1;
        let p = prefs.lock().unwrap();
        if p.dnd_enabled {
            timer::toggle_dnd(true);
        }
        timer::update_tray_title(&app, &format_time(s.remaining_secs));
    }
    s.clone()
}

#[tauri::command]
fn pause_timer(state: tauri::State<'_, SharedTimerState>) -> TimerState {
    let mut s = state.lock().unwrap();
    if s.status == Status::Running {
        s.status = Status::Paused;
    }
    s.clone()
}

#[tauri::command]
fn resume_timer(state: tauri::State<'_, SharedTimerState>) -> TimerState {
    let mut s = state.lock().unwrap();
    if s.status == Status::Paused {
        s.status = Status::Running;
    }
    s.clone()
}

#[tauri::command]
fn skip_stage(state: tauri::State<'_, SharedTimerState>) -> TimerState {
    let mut s = state.lock().unwrap();
    if s.status == Status::Running || s.status == Status::Paused {
        s.remaining_secs = 0;
        s.status = Status::Running;
    }
    s.clone()
}

#[tauri::command]
fn reset_timer(state: tauri::State<'_, SharedTimerState>, prefs: tauri::State<'_, SharedPreferences>, app: AppHandle) -> TimerState {
    let mut s = state.lock().unwrap();
    *s = TimerState::default();
    timer::update_tray_title(&app, "--:--");
    let p = prefs.lock().unwrap();
    if p.dnd_enabled {
        timer::toggle_dnd(false);
    }
    s.clone()
}

#[tauri::command]
fn get_timer_state(state: tauri::State<'_, SharedTimerState>) -> TimerState {
    state.lock().unwrap().clone()
}

#[tauri::command]
fn update_preferences(prefs: tauri::State<'_, SharedPreferences>, sound_enabled: bool, dnd_enabled: bool) -> AppPreferences {
    let mut p = prefs.lock().unwrap();
    p.sound_enabled = sound_enabled;
    p.dnd_enabled = dnd_enabled;
    p.clone()
}

#[tauri::command]
fn get_preferences(prefs: tauri::State<'_, SharedPreferences>) -> AppPreferences {
    prefs.lock().unwrap().clone()
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    let timer_state: SharedTimerState = Arc::new(Mutex::new(TimerState::default()));
    let preferences: SharedPreferences = Arc::new(Mutex::new(AppPreferences::default()));

    tauri::Builder::default()
        .plugin(tauri_plugin_shell::init())
        .plugin(tauri_plugin_store::Builder::default().build())
        .plugin(tauri_plugin_notification::init())
        .plugin(
            tauri_plugin_autostart::init(
                tauri_plugin_autostart::MacosLauncher::LaunchAgent,
                None,
            ),
        )
        .manage(timer_state.clone())
        .manage(preferences.clone())
        .invoke_handler(tauri::generate_handler![
            start_timer,
            pause_timer,
            resume_timer,
            skip_stage,
            reset_timer,
            get_timer_state,
            update_preferences,
            get_preferences,
        ])
        .setup(move |app| {
            if cfg!(debug_assertions) {
                app.handle().plugin(
                    tauri_plugin_log::Builder::default()
                        .level(log::LevelFilter::Info)
                        .build(),
                )?;
            }

            tray::create_tray(app.handle(), timer_state.clone())?;
            timer::spawn_timer_loop(app.handle().clone(), timer_state.clone(), preferences.clone());

            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
