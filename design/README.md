# 설계 결과물 (3단계, 2026-12-22 확정)

| 파일 | 내용 |
|---|---|
| [screens.md](screens.md) | 화면 목록, 흐름도, 정한 규칙 |
| [screens/](screens/) | 화면 그림과 흐름도 그림 |
| [api.md](api.md) | API 23개와 서버 규칙 |
| [erd.dbml](erd.dbml) · [erd.png](erd.png) | ERD (dbdiagram.io에 붙여 넣으면 그림) |
| [schema.sql](schema.sql) | 테이블 8개 (한글 주석, COMMENT 포함) |
| [seed.sql](seed.sql) · [check.sql](check.sql) | 화면과 같은 예시 데이터, 화면 숫자 확인 쿼리 |

실행 (저장소 루트에서, 1단계 compose가 떠 있을 때):
```bash
docker exec -i pill-postgres psql -U pill -d pillcare < design/schema.sql
docker exec -i pill-postgres psql -U pill -d pillcare < design/seed.sql
docker exec -i pill-postgres psql -U pill -d pillcare < design/check.sql
```
`check.sql`에서 12/30 달성률 60%, 12/31 오늘 목록 6줄, 위장약 7일분 중 3일째가 나오면 맞아요. 맨 끝의 중복 에러는 정상이에요.
