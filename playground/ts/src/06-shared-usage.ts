// shared 타입을 가져와 예시 데이터 만들기
import type { IntakeRecord, IntakeStatus, MedicationSchedule } from '../../../shared/src/index.ts';

const schedule: MedicationSchedule = {
  id: 10,
  medicationId: 1,
  schedule: { kind: 'DAILY', times: ['08:00', '20:00'] },
  mealTiming: 'AFTER_MEAL',
  doseQty: 1,
  startDate: '2026-12-22',
};

const records: IntakeRecord[] = [
  {
    id: 1,
    userId: 1,
    scheduleId: 10,
    scheduledAt: '2026-12-22T08:00:00+09:00',
    status: 'TAKEN',
    takenAt: '2026-12-22T08:10:00+09:00',
  },
  { id: 2, userId: 1, scheduleId: 10, scheduledAt: '2026-12-22T20:00:00+09:00', status: 'MISSED' },
  // { id: 3, userId: 1, scheduleId: 10, scheduledAt: '...', status: 'TAKEN' }, // ❌ TAKEN인데 takenAt 없음
];

for (const r of records) {
  // status로 좁히면 TAKEN일 때만 takenAt을 쓸 수 있어요
  const when = r.status === 'TAKEN' ? r.takenAt.slice(11, 16) : '-';
  const s: IntakeStatus = r.status;
  console.log(schedule.schedule.kind, s, when);
}
