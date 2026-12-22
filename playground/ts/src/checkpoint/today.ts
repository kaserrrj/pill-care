import type {
  DoseSchedule,
  IntakeRecord,
  MedicationSchedule,
} from '../../../../shared/src/index.ts';
import type { DoseRow, PlannedDose } from './types.ts';
import { weekdayOf } from './data.ts';

// 모듈 ④: 여기 도달하면 "처리 안 한 종류가 있다"는 뜻. 새 종류가 생기면 컴파일 에러로 알려 줌
function assertNever(x: never): never {
  throw new Error(`처리 안 한 경우: ${JSON.stringify(x)}`);
}

// 스케줄 하나 → 그날의 시각 목록 ('HH:mm'[])
function timesOf(schedule: DoseSchedule, date: string): string[] {
  switch (schedule.kind) {
    case 'DAILY':
      return schedule.times; // 여기서 schedule은 DAILY로 좁혀져서 times를 쓸 수 있음
    case 'WEEKLY':
      // 그날 요일이 days에 들어 있으면 그 시각 하나, 아니면 빈 배열
      return schedule.days.includes(weekdayOf(date)) ? [schedule.time] : [];
    case 'INTERVAL': {
      const out: string[] = [];
      // 0시부터 everyHours씩: 8이면 0, 8, 16
      for (let h = 0; h < 24; h += schedule.everyHours) {
        out.push(`${String(h).padStart(2, '0')}:00`); // 8 → '08:00'
      }
      return out;
    }
    default:
      return assertNever(schedule); // 세 경우를 다 처리해서 schedule은 never
  }
}

// 1) 그날 먹을 목록을 시각 순서로
export function dosesOn(schedules: MedicationSchedule[], date: string): PlannedDose[] {
  const doses: PlannedDose[] = [];
  for (const s of schedules) {
    for (const time of timesOf(s.schedule, date)) {
      doses.push({
        scheduleId: s.id,
        medicationId: s.medicationId,
        date,
        time,
        mealTiming: s.mealTiming,
      });
    }
  }
  // 'HH:mm'은 문자열 비교 = 시간 순서. 시각이 같으면(0) || 뒤의 약 번호로 비교
  return doses.toSorted((a, b) => a.time.localeCompare(b.time) || a.medicationId - b.medicationId);
}

// 2) 목록마다 상태 붙이기
export function dailyStatus(
  planned: PlannedDose[],
  records: IntakeRecord[],
  now: string,
): DoseRow[] {
  return planned.map((p) => {
    const at = `${p.date}T${p.time}`; // '2026-12-18T08:00': 기록의 scheduledAt과 같은 모양
    const rec = records.find((r) => r.scheduleId === p.scheduleId && r.scheduledAt === at);
    if (rec) return { ...p, status: rec.status }; // 기록이 있으면 그 상태
    // 기록이 없으면: 지난 시각이면 놓침, 아니면 아직 (같은 모양의 문자열이라 < 비교 가능)
    return { ...p, status: at < now ? 'MISSED' : 'PENDING' };
  });
}
