// macOS Do Not Disturb toggle via Shortcuts app.
// Requires user to create two macOS Shortcuts:
// - "Enable DND" — turns on Do Not Disturb Focus
// - "Disable DND" — turns off Do Not Disturb Focus

pub fn enable_dnd() {
    std::thread::spawn(|| {
        let _ = std::process::Command::new("shortcuts")
            .args(["run", "Enable DND"])
            .output();
    });
}

pub fn disable_dnd() {
    std::thread::spawn(|| {
        let _ = std::process::Command::new("shortcuts")
            .args(["run", "Disable DND"])
            .output();
    });
}
