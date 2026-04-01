use serde::{Deserialize, Serialize};
use std::collections::HashMap;

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct DailyStats {
    pub pomodoros: u32,
    pub focus_minutes: u32,
}

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Stats {
    pub total_pomodoros: u32,
    pub total_focus_minutes: u32,
    pub daily_stats: HashMap<String, DailyStats>,
}

impl Stats {
    pub fn record_pomodoro(&mut self, duration_minutes: u32) {
        self.total_pomodoros += 1;
        self.total_focus_minutes += duration_minutes;

        let today = chrono::Local::now().format("%Y-%m-%d").to_string();
        let daily = self.daily_stats.entry(today).or_default();
        daily.pomodoros += 1;
        daily.focus_minutes += duration_minutes;
    }

    pub fn today(&self) -> DailyStats {
        let today = chrono::Local::now().format("%Y-%m-%d").to_string();
        self.daily_stats.get(&today).cloned().unwrap_or_default()
    }
}
