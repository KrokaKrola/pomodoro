mod timer;
mod tray;

use std::sync::{Arc, Mutex};
use tauri::{AppHandle, Emitter, Manager};
use timer::{
    clear_tray_title, format_time, AppPreferences, SharedPreferences, SharedTimerState, Stage,
    Status, TimerState,
};

#[tauri::command]
fn start_timer(state: tauri::State<'_, SharedTimerState>, prefs: tauri::State<'_, SharedPreferences>, app: AppHandle) -> TimerState {
    let mut s = state.lock().unwrap();
    if s.status == Status::Idle {
        let p = prefs.lock().unwrap();
        s.status = Status::Running;
        if s.stage == Stage::Work && p.dnd_enabled {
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
fn skip_stage(state: tauri::State<'_, SharedTimerState>, prefs: tauri::State<'_, SharedPreferences>, app: AppHandle) -> TimerState {
    let mut s = state.lock().unwrap();
    if s.status == Status::Running || s.status == Status::Paused {
        let p = prefs.lock().unwrap();
        maybe_credit_partial_work(&s, &p, &app);
        drop(p);
        s.next_stage_skipped = true;
        s.remaining_secs = 0;
        s.status = Status::Running;
        clear_tray_title(&app);
    } else if s.status == Status::Idle && s.stage != Stage::Work {
        let p = prefs.lock().unwrap();
        let work_secs = Stage::Work.duration_secs_from_prefs(&p);
        let previous_stage = s.stage;
        s.stage = Stage::Work;
        s.remaining_secs = work_secs;
        s.total_stage_secs = work_secs;
        let payload = timer::StageChangedPayload {
            new_stage: Stage::Work,
            previous_stage,
            completed_pomodoros: s.completed_today,
            current_pomodoro: s.current_pomodoro,
            skipped: true,
            work_mins: p.work_mins,
        };
        drop(p);
        clear_tray_title(&app);
        let _ = app.emit("stage-changed", &payload);
    }
    s.clone()
}

/// Emits a `stage-changed` event crediting elapsed work minutes, if any meaningful
/// work time was logged (>= 1 min) before a reset.
pub fn maybe_credit_partial_work(s: &TimerState, _p: &AppPreferences, app: &AppHandle) {
    if s.stage != Stage::Work || s.status == Status::Idle {
        return;
    }
    let elapsed_secs = s.total_stage_secs.saturating_sub(s.remaining_secs);
    let elapsed_mins = elapsed_secs / 60;
    if elapsed_mins == 0 {
        return;
    }
    let _ = app.emit("partial-work-credited", elapsed_mins);
}

#[tauri::command]
fn reset_timer(state: tauri::State<'_, SharedTimerState>, prefs: tauri::State<'_, SharedPreferences>, app: AppHandle) -> TimerState {
    let mut s = state.lock().unwrap();
    let p = prefs.lock().unwrap();
    maybe_credit_partial_work(&s, &p, &app);
    let work_secs = Stage::Work.duration_secs_from_prefs(&p);
    *s = TimerState::default();
    s.remaining_secs = work_secs;
    s.total_stage_secs = work_secs;
    clear_tray_title(&app);
    if p.dnd_enabled {
        timer::toggle_dnd(false);
    }
    s.clone()
}

#[tauri::command]
fn adjust_time(state: tauri::State<'_, SharedTimerState>, app: AppHandle, delta_secs: i32) -> TimerState {
    let mut s = state.lock().unwrap();
    let new_remaining = (s.remaining_secs as i32 + delta_secs)
        .max(0)
        .min(s.total_stage_secs as i32) as u32;
    s.remaining_secs = new_remaining;
    if s.status == Status::Running || s.status == Status::Paused {
        timer::update_tray_title(&app, &format_time(s.remaining_secs));
    }
    s.clone()
}

#[tauri::command]
fn get_timer_state(state: tauri::State<'_, SharedTimerState>) -> TimerState {
    state.lock().unwrap().clone()
}

#[tauri::command]
fn restore_timer_state(
    state: tauri::State<'_, SharedTimerState>,
    prefs: tauri::State<'_, SharedPreferences>,
    app: AppHandle,
    stage: Stage,
    remaining_secs: u32,
    current_pomodoro: u8,
    completed_today: u32,
    total_stage_secs: u32,
) -> TimerState {
    let mut s = state.lock().unwrap();
    s.stage = stage;
    s.status = Status::Idle;
    s.remaining_secs = remaining_secs;
    s.current_pomodoro = current_pomodoro;
    s.completed_today = completed_today;
    s.total_stage_secs = total_stage_secs;
    s.next_stage_skipped = false;
    let p = prefs.lock().unwrap();
    // Apply saved duration if prefs have changed since last session
    let saved_total = stage.duration_secs_from_prefs(&p);
    if total_stage_secs != saved_total {
        s.total_stage_secs = saved_total;
        // Scale remaining proportionally so the ring looks right
        let ratio = remaining_secs as f64 / total_stage_secs.max(1) as f64;
        s.remaining_secs = (ratio * saved_total as f64).round() as u32;
    }
    clear_tray_title(&app);
    s.clone()
}

#[tauri::command]
fn update_preferences(prefs: tauri::State<'_, SharedPreferences>, sound_enabled: bool, dnd_enabled: bool, auto_start_next: bool, notifications_enabled: bool) -> AppPreferences {
    let mut p = prefs.lock().unwrap();
    p.sound_enabled = sound_enabled;
    p.dnd_enabled = dnd_enabled;
    p.auto_start_next = auto_start_next;
    p.notifications_enabled = notifications_enabled;
    p.clone()
}

#[tauri::command]
fn update_timer_settings(
    state: tauri::State<'_, SharedTimerState>,
    prefs: tauri::State<'_, SharedPreferences>,
    app: AppHandle,
    work_mins: u32,
    short_break_mins: u32,
    long_break_mins: u32,
    cycles_before_long_break: u8,
) -> AppPreferences {
    let mut p = prefs.lock().unwrap();
    p.work_mins = work_mins;
    p.short_break_mins = short_break_mins;
    p.long_break_mins = long_break_mins;
    p.cycles_before_long_break = cycles_before_long_break;
    let p_clone = p.clone();
    drop(p);

    // If idle, update the displayed remaining time to reflect new work duration
    let mut s = state.lock().unwrap();
    if s.status == Status::Idle {
        s.remaining_secs = Stage::Work.duration_secs_from_prefs(&p_clone);
        s.total_stage_secs = Stage::Work.duration_secs_from_prefs(&p_clone);
        clear_tray_title(&app);
    }

    p_clone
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
            adjust_time,
            get_timer_state,
            restore_timer_state,
            update_preferences,
            get_preferences,
            update_timer_settings,
        ])
        .on_window_event(|window, event| {
            if let tauri::WindowEvent::CloseRequested { api, .. } = event {
                api.prevent_close();
                let _ = window.hide();
            }
        })
        .setup(move |app| {
            if cfg!(debug_assertions) {
                app.handle().plugin(
                    tauri_plugin_log::Builder::default()
                        .level(log::LevelFilter::Info)
                        .build(),
                )?;
            }

            tray::create_tray(app.handle(), timer_state.clone(), preferences.clone())?;
            timer::spawn_timer_loop(app.handle().clone(), timer_state.clone(), preferences.clone());

            Ok(())
        })
        .build(tauri::generate_context!())
        .expect("error while building tauri application")
        .run(|app, event| {
            if let tauri::RunEvent::Reopen { .. } = event {
                if let Some(window) = app.get_webview_window("main") {
                    let _ = window.show().ok();
                    let _ = window.set_focus().ok();
                }
            }
        });
}
