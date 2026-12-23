// 약 한 개의 정보. 웹(React)과 앱(React Native)이 같이 써요.
// 3단계 화면·DB 설계에서 확정 (medication 테이블과 같은 모양, 컬럼은 snake_case → 속성은 camelCase)
export interface Medication {
  id: number;
  userId: number; // 누구의 약인지 (가족 공유 대비, 처음부터 넣어 둠)
  prescriptionId?: number; // 처방 묶음 ID (12/23 추가, 묶음 없이 등록한 약은 없음)
  name: string;
  itemSeq?: string; // 식약처 품목기준코드: 검색·사진으로 고른 약만 있음 (병용 주의 확인용)
  strength?: string; // 함량 '5mg', '25mcg' (단위가 여러 가지라 글자, 모르면 비움)
  memo?: string;
  createdAt: string; // ISO 날짜·시각 문자열 (JSON으로 주고받기 쉬움)
}

// 등록 폼 입력값: 서버가 정하는 id, userId(로그인 정보), createdAt은 뺀다
export type CreateMedicationInput = Omit<Medication, 'id' | 'userId' | 'createdAt'>;

// 수정 입력값: 바꿀 것만 보낸다
export type UpdateMedicationInput = Partial<CreateMedicationInput>;

// 값도 export 할 수 있어요 (타입과 달리 실행 때 남음)
export const MAX_NAME_LENGTH = 200; // 약 이름 최대 길이 (DB varchar(200)과 같게)
