/// Injectable "now", so time-based logic (today's list, retry backoff) can be
/// tested without waiting on the real clock.
typedef Clock = DateTime Function();

DateTime systemClock() => DateTime.now();
