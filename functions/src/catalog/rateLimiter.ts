/** Something that hands out permission for one provider request. */
export interface RequestBudget {
  tryTake(): boolean | Promise<boolean>;
}

/** In-memory token bucket (tests, and a single-process fallback). */
export class TokenBucket implements RequestBudget {
  private tokens: number;
  private last: number;

  constructor(
    private readonly capacity: number,
    private readonly refillPerMs: number,
    private readonly now: () => number = Date.now,
  ) {
    this.tokens = capacity;
    this.last = now();
  }

  /** Requests per minute convenience constructor. */
  static perMinute(n: number, now?: () => number): TokenBucket {
    return new TokenBucket(n, n / 60_000, now);
  }

  tryTake(): boolean {
    const t = this.now();
    this.tokens = Math.min(
      this.capacity,
      this.tokens + (t - this.last) * this.refillPerMs,
    );
    this.last = t;
    if (this.tokens < 1) return false;
    this.tokens -= 1;
    return true;
  }
}

/**
 * One budget shared by every function and instance (docs/04 §1.2). Tokens
 * come from [take], a Firestore-backed bucket, a few at a time: the lease
 * keeps writes to the shared document well under one a second, and leased
 * tokens expire after [leaseTtlMs] so an idle instance can't hoard them.
 * When [take] fails, the request is refused rather than risk overrunning
 * the provider's limit.
 */
export class SharedBudget implements RequestBudget {
  private leased = 0;
  private leasedAt = 0;
  private pending: Promise<void> | null = null;

  constructor(
    private readonly take: (wanted: number) => Promise<number>,
    private readonly lease = 3,
    private readonly leaseTtlMs = 10_000,
    private readonly now: () => number = Date.now,
  ) {}

  async tryTake(): Promise<boolean> {
    for (let attempt = 0; attempt < 2; attempt++) {
      if (this.leased > 0 && this.now() - this.leasedAt < this.leaseTtlMs) {
        this.leased -= 1;
        return true;
      }
      // One refill at a time per instance; concurrent callers share it.
      this.pending ??= this.refill().finally(() => (this.pending = null));
      await this.pending;
    }
    return false;
  }

  private async refill(): Promise<void> {
    let granted = 0;
    try {
      granted = await this.take(this.lease);
    } catch {
      granted = 0;
    }
    this.leased = granted;
    this.leasedAt = this.now();
  }
}

/**
 * Skips a provider for [cooldownMs] after [threshold] consecutive failures
 * (docs/04 §1.2: 5 failures → 60 s).
 */
export class CircuitBreaker {
  private failures = 0;
  private openedAt: number | null = null;

  constructor(
    private readonly threshold = 5,
    private readonly cooldownMs = 60_000,
    private readonly now: () => number = Date.now,
  ) {}

  canAttempt(): boolean {
    if (this.openedAt === null) return true;
    if (this.now() - this.openedAt >= this.cooldownMs) {
      // Half-open: allow one trial; a failure re-opens immediately.
      this.openedAt = null;
      this.failures = this.threshold - 1;
      return true;
    }
    return false;
  }

  recordSuccess(): void {
    this.failures = 0;
    this.openedAt = null;
  }

  recordFailure(): void {
    this.failures += 1;
    if (this.failures >= this.threshold) this.openedAt = this.now();
  }

  get isOpen(): boolean {
    return (
      this.openedAt !== null && this.now() - this.openedAt < this.cooldownMs
    );
  }
}
