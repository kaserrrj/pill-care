# pill-care 💊

약 복용 관리 앱을 만들면서 웹·백엔드·앱을 끝까지 공부하는 저장소입니다.

## 기능 (목표)

- 약 이름 검색 등록 (식약처 공공 API)
- 복용 체크와 알림, 날짜별 복용 달력
- 주간·월간 달성률 그래프, 병용금기 경고
- 사진으로 약 자동 등록 (AI)

## 기술

| 영역 | 기술                                    |
| ---- | --------------------------------------- |
| 웹   | TypeScript, React                       |
| 서버 | Java 21, Spring Boot, PostgreSQL, Redis |
| 앱   | React Native (Expo)                     |
| 배포 | Docker, Jenkins, GitHub Actions         |

## 폴더

- `frontend/` 웹, `backend/` API 서버, `app/` 모바일 앱, `shared/` 공용 타입
- `docs/` 학습 자료와 기록

## 로컬 실행

`.env.example`을 `.env`로 복사해 값을 채운 뒤 `docker compose up -d`
