// 복용 스케줄 (모듈 ④의 판별 유니온). 필드는 3단계 설계에서 확정해요.
export type MealTiming = 'BEFORE_MEAL' | 'AFTER_MEAL' | 'ANYTIME';

export type DoseSchedule =
  | { kind: 'DAILY'; times: string[] } // 매일 정해진 시각 'HH:mm'
  | { kind: 'WEEKLY'; days: number[]; time: string } // 요일 (0=일 ~ 6=토)
  | { kind: 'INTERVAL'; everyHours: number }; // N시간마다

// 약 하나와 스케줄 하나를 잇는 정보
export interface MedicationSchedule {
  id: number;
  medicationId: number;
  schedule: DoseSchedule;
  mealTiming: MealTiming;
  startDate: string; // 'YYYY-MM-DD'
  endDate?: string; // 없으면 계속 복용
}
