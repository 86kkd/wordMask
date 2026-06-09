const ONE_MINUTE_MS = 60 * 1000;

export function effectiveCycleStartedAt(cycleStartedAt: number, now: number = Date.now()): number {
  return cycleStartedAt > 0 ? Math.floor(cycleStartedAt) : now;
}

export function cycleDurationMs(periodMinutes: number): number {
  return periodMinutes * ONE_MINUTE_MS;
}

export function cycleDeadline(periodMinutes: number, cycleStartedAt: number, now: number = Date.now()): number {
  return effectiveCycleStartedAt(cycleStartedAt, now) + cycleDurationMs(periodMinutes);
}

export function remainingCycleMs(periodMinutes: number, cycleStartedAt: number, now: number = Date.now()): number {
  return cycleDeadline(periodMinutes, cycleStartedAt, now) - now;
}

export function safeScheduleDelayMs(delayMs: number): number {
  return delayMs < 1000 ? 1000 : Math.floor(delayMs);
}

export function remainingMinuteText(remainingMs: number): string {
  const minutes = Math.max(1, Math.ceil(remainingMs / ONE_MINUTE_MS));
  return `${minutes} 分钟`;
}

export function isCycleExpired(periodMinutes: number, cycleStartedAt: number, now: number = Date.now()): boolean {
  return remainingCycleMs(periodMinutes, cycleStartedAt, now) <= 0;
}
