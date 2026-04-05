use tauri::{
    menu::{Menu, MenuItem},
    tray::TrayIconBuilder,
    AppHandle, Manager,
};

use crate::timer::{format_time, SharedPreferences, SharedTimerState, Stage, Status};

pub fn create_tray(app: &AppHandle, state: SharedTimerState, prefs: SharedPreferences) -> tauri::Result<()> {
    let open_i = MenuItem::with_id(app, "open", "Open Pomodoro", true, None::<&str>)?;
    let start_i = MenuItem::with_id(app, "start", "Start", true, None::<&str>)?;
    let pause_i = MenuItem::with_id(app, "pause", "Pause", true, None::<&str>)?;
    let resume_i = MenuItem::with_id(app, "resume", "Resume", true, None::<&str>)?;
    let skip_i = MenuItem::with_id(app, "skip", "Skip", true, None::<&str>)?;
    let reset_i = MenuItem::with_id(app, "reset", "Reset", true, None::<&str>)?;
    let quit_i = MenuItem::with_id(app, "quit", "Quit", true, None::<&str>)?;

    let menu = Menu::with_items(
        app,
        &[&open_i, &start_i, &pause_i, &resume_i, &skip_i, &reset_i, &quit_i],
    )?;

    let state_clone = state.clone();
    let prefs_clone = prefs.clone();
    let app_handle = app.clone();

    let tray_icon_bytes = include_bytes!("../icons/tray-icon-template.png");
    let tray_img = image::load_from_memory(tray_icon_bytes).map_err(|e| tauri::Error::Io(std::io::Error::new(std::io::ErrorKind::Other, e)))?;
    let tray_rgba = tray_img.to_rgba8();
    let (tw, th) = tray_rgba.dimensions();
    let tray_icon = tauri::image::Image::new_owned(tray_rgba.into_raw(), tw, th);

    TrayIconBuilder::with_id("main")
        .icon(tray_icon)
        .icon_as_template(true)
        .tooltip("Pomodoro Timer")
        .menu(&menu)
        .show_menu_on_left_click(false)
        .on_tray_icon_event(move |_tray, event| {
            if let tauri::tray::TrayIconEvent::Click { .. } = event {
                if let Some(window) = _tray.app_handle().get_webview_window("main") {
                    let _ = window.show();
                    let _ = window.set_focus();
                }
            }
        })
        .on_menu_event(move |_app, event| {
            let mut s = state_clone.lock().unwrap();
            match event.id().as_ref() {
                "open" => {
                    if let Some(window) = _app.get_webview_window("main") {
                        let _ = window.show();
                        let _ = window.set_focus();
                    }
                }
                "start" => {
                    if s.status == Status::Idle {
                        let p = prefs_clone.lock().unwrap();
                        let work_secs = Stage::Work.duration_secs_from_prefs(&p);
                        drop(p);
                        s.status = Status::Running;
                        s.stage = Stage::Work;
                        s.remaining_secs = work_secs;
                        s.total_stage_secs = work_secs;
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
                        let p = prefs_clone.lock().unwrap();
                        crate::maybe_credit_partial_work(&s, &p, &app_handle);
                        drop(p);
                        s.next_stage_skipped = true;
                        s.remaining_secs = 0;
                        s.status = Status::Running;
                        crate::timer::clear_tray_title(&app_handle);
                    }
                }
                "reset" => {
                    let p = prefs_clone.lock().unwrap();
                    let work_secs = Stage::Work.duration_secs_from_prefs(&p);
                    crate::maybe_credit_partial_work(&s, &p, &app_handle);
                    drop(p);
                    *s = Default::default();
                    s.remaining_secs = work_secs;
                    s.total_stage_secs = work_secs;
                    crate::timer::clear_tray_title(&app_handle);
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
