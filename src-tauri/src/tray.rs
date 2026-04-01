use tauri::{
    menu::{Menu, MenuItem},
    tray::TrayIconBuilder,
    AppHandle,
};

use crate::timer::{format_time, SharedTimerState, Stage, Status};

pub fn create_tray(app: &AppHandle, state: SharedTimerState) -> tauri::Result<()> {
    let start_i = MenuItem::with_id(app, "start", "Start", true, None::<&str>)?;
    let pause_i = MenuItem::with_id(app, "pause", "Pause", true, None::<&str>)?;
    let resume_i = MenuItem::with_id(app, "resume", "Resume", true, None::<&str>)?;
    let skip_i = MenuItem::with_id(app, "skip", "Skip", true, None::<&str>)?;
    let reset_i = MenuItem::with_id(app, "reset", "Reset", true, None::<&str>)?;
    let quit_i = MenuItem::with_id(app, "quit", "Quit", true, None::<&str>)?;

    let menu = Menu::with_items(
        app,
        &[&start_i, &pause_i, &resume_i, &skip_i, &reset_i, &quit_i],
    )?;

    let state_clone = state.clone();
    let app_handle = app.clone();

    TrayIconBuilder::with_id("main")
        .title("--:--")
        .tooltip("Pomodoro Timer")
        .menu(&menu)
        .show_menu_on_left_click(true)
        .on_menu_event(move |_app, event| {
            let mut s = state_clone.lock().unwrap();
            match event.id().as_ref() {
                "start" => {
                    if s.status == Status::Idle {
                        s.status = Status::Running;
                        s.stage = Stage::Work;
                        s.remaining_secs = Stage::Work.duration_secs();
                        s.total_stage_secs = Stage::Work.duration_secs();
                        s.current_pomodoro = 1;
                        crate::timer::toggle_dnd(true);
                        let title = format_time(s.remaining_secs);
                        if let Some(tray) = app_handle.tray_by_id("main") {
                            let _ = tray.set_title(Some(&title));
                        }
                    }
                }
                "pause" => {
                    if s.status == Status::Running {
                        s.status = Status::Paused;
                    }
                }
                "resume" => {
                    if s.status == Status::Paused {
                        s.status = Status::Running;
                    }
                }
                "skip" => {
                    if s.status == Status::Running || s.status == Status::Paused {
                        s.remaining_secs = 0;
                        s.status = Status::Running;
                    }
                }
                "reset" => {
                    *s = Default::default();
                    if let Some(tray) = app_handle.tray_by_id("main") {
                        let _ = tray.set_title(Some("--:--"));
                    }
                }
                "quit" => {
                    std::process::exit(0);
                }
                _ => {}
            }
        })
        .build(app)?;

    Ok(())
}
