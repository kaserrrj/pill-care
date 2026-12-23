# API 목록 (2026-12-22 확정, 12-23 증상별 묶음 추가, 26개)

4단계 React의 가짜 서버와 6단계 Spring Boot 백엔드가 이 목록을 그대로 써요. 주소는 모두 `/api`로 시작해요.

## 회원·설정 (7)
| API | 하는 일 | 화면 |
|---|---|---|
| `POST /api/auth/signup` | 회원가입 | S01-2 |
| `POST /api/auth/login` | 로그인 | S01 |
| `POST /api/auth/refresh` | 토큰 다시 받기 | 공통 |
| `POST /api/auth/logout` | 로그아웃 | S11 |
| `DELETE /api/users/me` | 회원 탈퇴 (플래그) | S11 |
| `GET /api/settings` | 설정 보기 | S11 |
| `PATCH /api/settings` | 설정 바꾸기 | S11 |

## 약 (7)
| API | 하는 일 | 화면 |
|---|---|---|
| `GET /api/medications` | 약 목록 (먹는 중과 복용 끝난 약을 한 번에, 증상 정보 포함) | S03 |
| `GET /api/medications/{id}` | 약 하나와 일정 | S04 |
| `POST /api/medications` | 약과 일정을 한 번에 등록 | S04 |
| `POST /api/medications/batch` | 여러 약을 한 번에 등록 (모두 저장되거나 모두 안 됨). 증상·병원·처방일을 같이 보내면 증상 묶음(prescription)도 만듦 | S10 |
| `PUT /api/medications/{id}` | 약과 일정을 한 번에 수정 | S04 |
| `PATCH /api/medications/{id}/period` | 기간 연장, 복용 끝내기 | S04 |
| `DELETE /api/medications/{id}` | 삭제 (플래그) | S04 |

## 증상 묶음 = 처방 (2, 12/23 추가)
| API | 하는 일 | 화면 |
|---|---|---|
| `PATCH /api/prescriptions/{id}` | 증상 이름·병원·처방일 수정 | S03 |
| `PATCH /api/prescriptions/{id}/period` | 전체 기간 연장, 복용 끝내기 (증상 아래 약들의 일정 종료일을 한 번에) | S03 |

## 약 검색·사진 (3)
| API | 하는 일 | 화면 |
|---|---|---|
| `GET /api/drugs?name=` | 식약처 약 검색 | S04 |
| `GET /api/drugs/interactions?itemSeq=111,222` | 병용 주의 확인 (먹는 약 + 새 약 여러 개끼리도) | S04, S10 |
| `POST /api/prescriptions/scan` | 약봉투 사진 읽기 | S09 |

## 복용 기록·통계 (7)
| API | 하는 일 | 화면 |
|---|---|---|
| `GET /api/intakes?date=2026-12-22` | 그날 먹을 약과 상태 (오늘 화면과 날짜 상세가 같이 씀) | S02, S06 |
| `POST /api/intakes` | 먹음·건너뜀 체크 | S02 |
| `POST /api/intakes/batch` | 증상째 먹음·건너뜀 (같은 증상 + 같은 시각의 약 모두) | S02 |
| `PATCH /api/intakes/{id}` | 지난 기록 고치기 | S06-2 |
| `DELETE /api/intakes/{id}` | 체크 되돌리기 (플래그) | S02 |
| `GET /api/calendar?month=2026-12` | 날짜별 달성률 | S05 |
| `GET /api/stats?from=2026-12-01&to=2026-12-22` | 기간 달성률, 자주 놓치는 시각 | S07 |

## 서버가 지킬 규칙
1. 사용자 ID는 요청으로 받지 않고 로그인 토큰에서 꺼내요. 남의 약 번호를 넣으면 404를 돌려줘요.
2. 같은 회차를 두 번 체크하면 새로 저장하지 않고 409(이미 있음)를 돌려줘요. 증상째 체크는 이미 체크한 약은 그대로 두고 나머지만 저장해요.
3. 약을 수정할 때 시각이나 주기가 바뀌면 새 일정을 만들고, 종료일만 바뀌면 기존 일정의 날짜만 고쳐요. 그날 체크한 기록이 있으면 새 일정은 내일부터예요.
4. `GET /api/intakes`는 오늘 날짜면 삭제한 약을 빼고, 지난 날짜면 포함해요. 되돌린 기록은 항상 빼요.
5. `GET /api/intakes`는 약마다 증상 묶음 ID·이름을 같이 보내요. 화면이 같은 증상 + 같은 시각을 한 줄로 묶어요(약 1개여도).
6. 저장할 때마다 공통 6컬럼을 채우고 변경 이력(change_history)을 남겨요 (JPA Auditing + 엔티티 리스너, DB 트리거 안 씀). 자정 놓침 배치는 공통 컬럼만 채우고 이력은 남기지 않아요.
