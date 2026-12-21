// 복용 기록. "TAKEN이면 takenAt 필수"를 판별 유니온으로 표현해요.
interface IntakeBase {
  id: number;
  userId: number;
  scheduleId: number;
  scheduledAt: string; // 먹어야 했던 시각 (ISO)
}

export type IntakeRecord =
  | (IntakeBase & { status: 'TAKEN'; takenAt: string }) // 먹었으면 실제 시각 필수
  | (IntakeBase & { status: 'SKIPPED' | 'MISSED' }); // 건너뜀·놓침은 takenAt 없음

export type IntakeStatus = IntakeRecord['status']; // 'TAKEN' | 'SKIPPED' | 'MISSED'
