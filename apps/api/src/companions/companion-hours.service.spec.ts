import { MemoryHangwiseData } from "../data/memory-hangwise-data";
import { addDays, bangkokDate, buildDemoDataset, DemoProfileIds, slotOn } from "../demo/dataset";
import { DemoUserIds } from "../demo/personas";
import type { Actor } from "../domain/types";
import { CompanionHoursService } from "./companion-hours.service";

const fixedNow = new Date("2026-11-08T02:00:00.000Z");

function harness() {
  const dataset = buildDemoDataset(fixedNow);
  const data = new MemoryHangwiseData(dataset);
  const service = new CompanionHoursService(data);
  const actor = (id: string): Actor => {
    const user = dataset.users.find((row) => row.id === id);
    if (!user) throw new Error(`missing ${id}`);
    return { userId: user.id, role: user.role, displayName: user.displayName, isDemo: true };
  };
  return { data, service, actor };
}

describe("CompanionHoursService", () => {
  it("defaults to 11:00-23:00 Bangkok", async () => {
    const { service, actor } = harness();
    const hours = await service.get(actor(DemoUserIds.maya), fixedNow);
    expect(hours).toMatchObject({ opensAt: "11:00", closesAt: "23:00", timezone: "Asia/Bangkok", isDefault: true });
  });

  it("seeds windows from 04:00Z to 16:00Z, which is 11:00-23:00 in Bangkok", async () => {
    const { data } = harness();
    const [window] = (await data.listAvailability(DemoProfileIds.maya)).filter((row) => row.endsAt > fixedNow);
    expect(window.startsAt.getUTCHours()).toBe(4);
    expect(window.endsAt.getUTCHours()).toBe(16);
  });

  it("replaces the next fourteen days and keeps earlier windows", async () => {
    const { data, service, actor } = harness();
    const before = await data.listAvailability(DemoProfileIds.kenji);
    const past = before.filter((row) => row.endsAt <= fixedNow);
    expect(past.length).toBeGreaterThan(0);
    const result = await service.set(actor(DemoUserIds.kenji), { opensAt: "12:30", closesAt: "21:00" }, fixedNow);
    expect(result).toMatchObject({ opensAt: "12:30", closesAt: "21:00", isDefault: false });
    const after = await data.listAvailability(DemoProfileIds.kenji);
    expect(after.filter((row) => row.endsAt <= fixedNow)).toHaveLength(past.length);
    const upcoming = after.filter((row) => row.endsAt > fixedNow);
    expect(upcoming).toHaveLength(14);
    for (const window of upcoming) {
      expect((window.endsAt.getTime() - window.startsAt.getTime()) / 3_600_000).toBe(8.5);
    }
    expect((await service.get(actor(DemoUserIds.kenji), fixedNow)).opensAt).toBe("12:30");
    expect((await data.listAudit(50)).some((entry) => entry.action === "companion.hours.set")).toBe(true);
  });

  it("allows closing at midnight", async () => {
    const { service, actor } = harness();
    const result = await service.set(actor(DemoUserIds.kenji), { opensAt: "18:00", closesAt: "24:00" }, fixedNow);
    expect(result.closesAt).toBe("24:00");
  });

  it("rejects customers, odd minutes, and windows under an hour", async () => {
    const { service, actor } = harness();
    await expect(service.set(actor(DemoUserIds.alex), { opensAt: "11:00", closesAt: "23:00" }, fixedNow)).rejects.toMatchObject({ status: 403 });
    await expect(service.set(actor(DemoUserIds.kenji), { opensAt: "11:15", closesAt: "23:00" }, fixedNow)).rejects.toMatchObject({
      code: "INVALID_HOURS",
      status: 422,
    });
    await expect(service.set(actor(DemoUserIds.kenji), { opensAt: "12:00", closesAt: "12:30" }, fixedNow)).rejects.toMatchObject({ code: "INVALID_HOURS" });
    await expect(service.set(actor(DemoUserIds.kenji), { opensAt: "24:00", closesAt: "24:00" }, fixedNow)).rejects.toMatchObject({ code: "INVALID_HOURS" });
  });

  it("refuses hours that strand an accepted booking", async () => {
    const { service, actor } = harness();
    // Maya has an accepted date two days out at 11:00-13:00.
    await expect(service.set(actor(DemoUserIds.maya), { opensAt: "14:00", closesAt: "23:00" }, fixedNow)).rejects.toMatchObject({
      code: "HOURS_CONFLICT",
      status: 409,
    });
    const ok = await service.set(actor(DemoUserIds.maya), { opensAt: "11:00", closesAt: "20:00" }, fixedNow);
    expect(ok.closesAt).toBe("20:00");
  });

  it("makes the new hours the bookable range", async () => {
    const { data, service, actor } = harness();
    await service.set(actor(DemoUserIds.kenji), { opensAt: "15:00", closesAt: "23:00" }, fixedNow);
    const day = addDays(bangkokDate(fixedNow), 6);
    const windows = await data.listAvailability(DemoProfileIds.kenji);
    const inside = slotOn(day, 15, 2);
    expect(windows.some((row) => row.startsAt <= inside.startsAt && row.endsAt >= inside.endsAt)).toBe(true);
    const early = slotOn(day, 11, 2);
    expect(windows.some((row) => row.startsAt <= early.startsAt && row.endsAt >= early.endsAt)).toBe(false);
  });
});
