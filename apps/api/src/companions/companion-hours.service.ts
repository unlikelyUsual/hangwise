import { Inject, Injectable } from "@nestjs/common";
import { HANGWISE_DATA, type HangwiseData } from "../data/hangwise-data";
import { DomainError } from "../domain/errors";
import {
  addBangkokDays,
  bangkokDayStart,
  DEFAULT_CLOSES_MINUTE,
  DEFAULT_OPENS_MINUTE,
  formatHm,
  HOURS_HORIZON_DAYS,
  insideHours,
  minuteOfBangkokDay,
  parseHm,
  windowFromDayStart,
} from "../domain/hours";
import type { Actor, PublicCompanion } from "../domain/types";

export type HoursView = {
  opensAt: string;
  closesAt: string;
  timezone: "Asia/Bangkok";
  daysAhead: number;
  isDefault: boolean;
  demo: true;
};

/**
 * A companion sets one daily opening time and closing time. Customers book inside
 * those hours. Under the hood the hours are the published availability windows,
 * one per Bangkok day for the next two weeks.
 */
@Injectable()
export class CompanionHoursService {
  constructor(@Inject(HANGWISE_DATA) private readonly data: HangwiseData) {}

  async get(actor: Actor, now: Date = new Date()): Promise<HoursView> {
    const profile = await this.requireProfile(actor);
    const windows = await this.data.listAvailability(profile.id);
    const next = windows.find((window) => window.endsAt.getTime() > now.getTime());
    const opens = next ? minuteOfBangkokDay(next.startsAt) : DEFAULT_OPENS_MINUTE;
    const closes = next
      ? Math.round((next.endsAt.getTime() - bangkokDayStart(next.startsAt).getTime()) / 60_000)
      : DEFAULT_CLOSES_MINUTE;
    return present(opens, closes);
  }

  async set(actor: Actor, input: { opensAt: string; closesAt: string }, now: Date = new Date()): Promise<HoursView> {
    const profile = await this.requireProfile(actor);
    const opens = parseHm(input.opensAt, false);
    const closes = parseHm(input.closesAt, true);
    if (opens == null || closes == null) {
      throw new DomainError("INVALID_HOURS", "Use 30-minute times such as 11:00 or 23:30. Closing can be 24:00.", 422);
    }
    if (closes - opens < 60) {
      throw new DomainError("INVALID_HOURS", "Stay open at least one hour so a one-hour date fits.", 422);
    }
    // Do not strand a date that is already agreed: accepted and held bookings must still fit.
    const bookings = await this.data.listBookingsForCompanion(profile.id);
    const stranded = bookings.some(
      (booking) =>
        (booking.status === "accepted" || booking.status === "hold") &&
        booking.endsAt.getTime() > now.getTime() &&
        !insideHours(booking.startsAt, booking.endsAt, opens, closes),
    );
    if (stranded) {
      throw new DomainError(
        "HOURS_CONFLICT",
        "An accepted or held booking falls outside those hours. Cancel it first, or keep it inside your hours.",
        409,
      );
    }
    const today = bangkokDayStart(now);
    const windows = Array.from({ length: HOURS_HORIZON_DAYS }, (_, offset) =>
      windowFromDayStart(addBangkokDays(today, offset), opens, closes),
    );
    await this.data.replaceAvailability(profile.id, today, windows);
    await this.data.writeAudit({
      actorUserId: actor.userId,
      action: "companion.hours.set",
      entityType: "companion_profile",
      entityId: profile.id,
      metadata: { opensAt: formatHm(opens), closesAt: formatHm(closes), days: HOURS_HORIZON_DAYS },
    });
    return present(opens, closes);
  }

  private async requireProfile(actor: Actor): Promise<PublicCompanion> {
    if (actor.role !== "companion") {
      throw new DomainError("FORBIDDEN", "Only a companion can manage opening hours.", 403);
    }
    const profile = await this.data.getCompanionByUserId(actor.userId);
    if (!profile) throw new DomainError("NOT_FOUND", "Companion profile not found.", 404);
    return profile;
  }
}

function present(opens: number, closes: number): HoursView {
  return {
    opensAt: formatHm(opens),
    closesAt: formatHm(closes),
    timezone: "Asia/Bangkok",
    daysAhead: HOURS_HORIZON_DAYS,
    isDefault: opens === DEFAULT_OPENS_MINUTE && closes === DEFAULT_CLOSES_MINUTE,
    demo: true,
  };
}
