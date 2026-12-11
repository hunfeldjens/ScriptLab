pub mod clock;
pub mod error;

pub use clock::{check_interrupted, sleep_interruptible, INTERRUPTED};
pub use error::{Error, Result};
