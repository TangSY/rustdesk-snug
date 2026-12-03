use crate::viewport::Viewport;
use serde::Deserialize;
use std::time::{Duration, Instant};

const ROTATION_SETTLE: Duration = Duration::from_millis(300);
const RETAIN_SCREEN: Duration = Duration::from_secs(15);

#[derive(Clone, Copy, Debug, Deserialize, Eq, PartialEq)]
#[serde(deny_unknown_fields)]
pub struct RemoteViewport {
    pub session: u32,
    pub width: u32,
    pub height: u32,
}

impl RemoteViewport {
    pub fn display_mode(self) -> Option<Viewport> {
        Viewport {
            width: self.width,
            height: self.height,
        }
        .mode()
    }
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum SessionSample {
    Active(RemoteViewport),
    Idle,
    Unavailable,
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum DisplayAction {
    Apply(Viewport),
    Remove,
}

#[derive(Clone, Copy, Default)]
pub struct DisplaySession {
    applied: Option<Viewport>,
    pending: Option<(RemoteViewport, Instant)>,
    idle_since: Option<Instant>,
}

impl DisplaySession {
    /// 每次只依据最新会话调整显示器。调用方在系统操作成功后才确认，
    /// 失败时下次观测可以重试，不能当成已经改变了屏幕。
    pub fn observe(&mut self, sample: SessionSample, now: Instant) -> Option<DisplayAction> {
        if let SessionSample::Active(viewport) = sample {
            if let Some(mode) = viewport.display_mode() {
                self.idle_since = None;
                if self.applied == Some(mode) {
                    self.pending = None;
                    return None;
                }
                let pending = self.pending.get_or_insert((viewport, now));
                if pending.0 != viewport {
                    *pending = (viewport, now);
                }
                return (now.saturating_duration_since(pending.1) >= ROTATION_SETTLE)
                    .then_some(DisplayAction::Apply(mode));
            }
        }
        self.pending = None;
        let idle_since = *self.idle_since.get_or_insert(now);
        (self.applied.is_some() && now.saturating_duration_since(idle_since) >= RETAIN_SCREEN)
            .then_some(DisplayAction::Remove)
    }

    pub fn applied(&mut self, action: DisplayAction) {
        self.applied = match action {
            DisplayAction::Apply(viewport) => Some(viewport),
            DisplayAction::Remove => None,
        };
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn phone(session: u32, width: u32, height: u32) -> SessionSample {
        SessionSample::Active(RemoteViewport {
            session,
            width,
            height,
        })
    }

    #[test]
    fn waits_for_stable_rotation_and_only_records_a_successful_apply() {
        let mut display = DisplaySession::default();
        let started = Instant::now();
        let portrait = phone(42, 1080, 2340);
        let landscape = phone(42, 2340, 1080);
        assert_eq!(display.observe(portrait, started), None);
        assert_eq!(
            display.observe(landscape, started + Duration::from_millis(200)),
            None
        );
        let action = DisplayAction::Apply(Viewport {
            width: 2340,
            height: 1080,
        });
        assert_eq!(
            display.observe(landscape, started + Duration::from_millis(500)),
            Some(action)
        );
        assert_eq!(
            display.observe(landscape, started + Duration::from_millis(600)),
            Some(action)
        );
        display.applied(action);
        assert_eq!(
            display.observe(landscape, started + Duration::from_millis(700)),
            None
        );
    }

    #[test]
    fn keeps_the_screen_through_a_short_disconnect() {
        let mut display = DisplaySession::default();
        let started = Instant::now();
        let portrait = Viewport {
            width: 1080,
            height: 2340,
        };
        display.applied(DisplayAction::Apply(portrait));
        assert_eq!(display.observe(SessionSample::Idle, started), None);
        assert_eq!(
            display.observe(phone(43, 1080, 2340), started + Duration::from_secs(10)),
            None
        );
        assert_eq!(
            display.observe(
                SessionSample::Unavailable,
                started + Duration::from_secs(11)
            ),
            None
        );
        assert_eq!(
            display.observe(SessionSample::Idle, started + Duration::from_secs(26)),
            Some(DisplayAction::Remove)
        );
        display.applied(DisplayAction::Remove);
        assert_eq!(
            display.observe(SessionSample::Idle, started + Duration::from_secs(28)),
            None
        );
    }

    #[test]
    fn invalid_profiles_do_not_keep_a_stale_screen_alive() {
        let mut display = DisplaySession::default();
        display.applied(DisplayAction::Apply(Viewport {
            width: 1080,
            height: 2340,
        }));
        let started = Instant::now();
        let invalid = phone(42, 256, 16384);
        assert_eq!(display.observe(invalid, started), None);
        assert_eq!(
            display.observe(invalid, started + RETAIN_SCREEN),
            Some(DisplayAction::Remove)
        );
    }
}
