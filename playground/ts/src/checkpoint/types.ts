import type { MealTiming, IntakeStatus } from '../../../../shared/src/index.ts';

// 그날 먹어야 할 한 번
export interface PlannedDose {
  scheduleId: number;
  medicationId: number;
  date: string; // 'YYYY-MM-DD'
  time: string; // 'HH:mm'
  mealTiming: MealTiming;
}

// 화면에 보일 상태: 기록 상태 3개 + 아직(PENDING)
export type DoseStatus = IntakeStatus | 'PENDING';

export interface DoseRow extends PlannedDose {
  status: DoseStatus;
}
