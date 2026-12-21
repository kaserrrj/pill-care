// 약 한 개의 정보. 웹(React)과 앱(React Native)이 같이 써요.
// 필드는 예시예요. 3단계 화면·DB 설계에서 테이블과 대조해 확정해요.
export interface Medication {
  id: number;
  userId: number; // 누구의 약인지 (가족 공유 대비, 처음부터 넣어 둠)
  name: string;
  doseMg: number;
  memo?: string;
  createdAt: string; // ISO 날짜·시각 문자열 (JSON으로 주고받기 쉬움)
}

// 등록 폼 입력값: 서버가 정하는 id, userId(로그인 정보), createdAt은 뺀다
export type CreateMedicationInput = Omit<Medication, 'id' | 'userId' | 'createdAt'>;

// 수정 입력값: 바꿀 것만 보낸다
export type UpdateMedicationInput = Partial<CreateMedicationInput>;

// 값도 export 할 수 있어요 (타입과 달리 실행 때 남음)
export const MAX_DOSE_MG = 4000;
