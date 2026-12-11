use std::sync::atomic::{AtomicBool, Ordering};
use std::thread;
use std::time::{Duration, Instant};

use crate::{Error, Result};

/// Set by the Ctrl+C handler; every wait loop checks it
pub static INTERRUPTED: AtomicBool = AtomicBool::new(false);

/// Longest single sleep, so Ctrl+C takes effect quickly
const MAXIMUM_SLEEP: Duration = Duration::from_millis(50);

pub fn check_interrupted() -> Result<()> {
    if INTERRUPTED.load(Ordering::SeqCst) {
        Err(Error::Interrupted)
    } else {
        Ok(())
    }
}

/// Sleeps, but returns immediately on Ctrl+C
pub fn sleep_interruptible(seconds: f64) -> Result<()> {
    let clock = Clock::new();
    clock.wait_until(seconds.max(0.0))
}

/// Seconds since creation, used as the playback timeline
pub struct Clock {
    origin: Instant,
}

impl Default for Clock {
    fn default() -> Self {
        Self::new()
    }
}

impl Clock {
    pub fn new() -> Self {
        Self { origin: Instant::now() }
    }

    pub fn now(&self) -> f64 {
        self.origin.elapsed().as_secs_f64()
    }

    /// Sleeps until the deadline without busy-waiting. The kernel wakes up to within
    /// about 0.1 ms; sleeps in chunks of at most 50 ms so Ctrl+C takes effect
    pub fn wait_until(&self, deadline: f64) -> Result<()> {
        loop {
            check_interrupted()?;
            let remaining = deadline - self.now();
            if remaining <= 0.0 {
                return Ok(());
            }
            thread::sleep(Duration::from_secs_f64(remaining).min(MAXIMUM_SLEEP));
        }
    }
}
