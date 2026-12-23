// ── 준비된 부분: 가짜 API와 날짜 도우미. 그대로 두세요 ──
import type { IntakeRecord, MedicationSchedule } from '../../../../shared/src/index.ts';

const sleep = (ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms));

// 지금 시각 (실행할 때마다 결과가 같도록 고정)
export const NOW = '2026-12-18T13:00';

// 날짜 도우미: 'YYYY-MM-DD' 문자열만 다뤄요
export function weekdayOf(date: string): number {
  return new Date(`${date}T00:00:00Z`).getUTCDay(); // 0=일 ~ 6=토
}
// 가짜 API 1: 스케줄 (300ms)
export async function fetchSchedules(): Promise<MedicationSchedule[]> {
  await sleep(300);
  return [
    {
      id: 1,
      medicationId: 1,
      mealTiming: 'AFTER_MEAL',
      doseQty: 1,
      startDate: '2026-12-01',
      schedule: { kind: 'DAILY', times: ['08:00', '20:00'] },
    },
    {
      id: 2,
      medicationId: 2,
      mealTiming: 'BEFORE_MEAL',
      doseQty: 1,
      startDate: '2026-12-01',
      schedule: { kind: 'WEEKLY', days: [1, 3, 5], time: '09:00' },
    }, // 월·수·금
    {
      id: 3,
      medicationId: 3,
      mealTiming: 'ANYTIME',
      doseQty: 1,
      startDate: '2026-12-01',
      schedule: { kind: 'INTERVAL', everyHours: 8 },
    }, // 00:00, 08:00, 16:00
  ];
}

// 가짜 API 2: 그날의 복용 기록 (300ms). 먹은 것과 건너뛴 것만 있어요
export async function fetchIntakes(date: string): Promise<IntakeRecord[]> {
  await sleep(300);
  let id = 100;
  const r = (scheduleId: number, at: string, status: 'TAKEN' | 'SKIPPED'): IntakeRecord =>
    status === 'TAKEN'
      ? { id: id++, userId: 1, scheduleId, scheduledAt: at, status, takenAt: at }
      : { id: id++, userId: 1, scheduleId, scheduledAt: at, status };
  const all = [
    r(1, '2026-12-16T08:00', 'TAKEN'),
    r(1, '2026-12-16T20:00', 'SKIPPED'),
    r(1, '2026-12-18T08:00', 'TAKEN'),
    r(2, '2026-12-18T09:00', 'TAKEN'),
    r(3, '2026-12-18T08:00', 'TAKEN'),
  ];
  return all.filter((x) => x.scheduledAt.startsWith(date));
}
