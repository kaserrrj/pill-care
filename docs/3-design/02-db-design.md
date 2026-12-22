# 모듈 ② DB 설계 (ERD)

## 목표
- 모듈 ①의 "화면별 데이터 목록"에서 **테이블과 관계**를 뽑아 ERD로 그린다
- 2단계 TS 타입(`shared/src`)과 테이블을 **대조표**로 맞추고, 다른 점을 설명할 수 있다
- 확장성 포인트: 모든 데이터에 **사용자 ID**, 가족 공유는 **별도 권한 테이블**
- `design/schema.sql`을 1단계에서 띄운 PostgreSQL에 **실제로 만들고** 조회해 본다

## 건너뛰기 체크
(DB 설계는 실무 경험이 있으니 대부분 넘어가도 될 거예요. 3, 4번만 확인하세요.)
1. 1:N 관계에서 외래키는 어느 쪽 테이블에 들어가나?
2. 정규화를 너무 많이 하면 생기는 문제는?
3. TS의 판별 유니온(`DoseSchedule`)을 테이블로 저장하는 방법 세 가지는?
4. PostgreSQL에서 Oracle 시퀀스 대신 많이 쓰는 자동 증가 방법은?

## 원리 1: 화면 데이터와 테이블 모양은 다르다
```mermaid
flowchart LR
  subgraph 화면["S05 달력 화면이 원하는 모양"]
    V["12/30 → 50%<br/>12/31 → 100%"]
  end
  subgraph 저장["테이블에 저장된 모양"]
    R1["intake_record<br/>12/30 08:00 TAKEN<br/>12/30 20:00 MISSED<br/>12/31 08:00 TAKEN"]
  end
  R1 -->|"GROUP BY 날짜<br/>count(TAKEN)/count(*)"| V
```
- 테이블은 **사실(먹었다/안 먹었다) 하나하나**를 저장하고, 화면은 그걸 **모으고 계산한 결과**를 보여줘요.
- 그래서 "달성률" 같은 계산값은 컬럼으로 만들지 않아요. 저장하면 기록을 고칠 때마다 달성률도 같이 고쳐야 하고, 하나라도 빠뜨리면 값이 어긋나요(정규화가 막으려는 "이상 현상").
- 모듈 ①에서 나눈 **저장된 값 / 계산된 값**이 여기서 그대로 쓰여요.

## 원리 2: 사용자 ID와 권한 테이블 (확장성)
```mermaid
erDiagram
  app_user ||--o{ medication : "가진다"
  app_user ||--o{ intake_record : "기록한다"
  app_user ||--o{ share_permission : "주인(owner)"
  app_user ||--o{ share_permission : "보는 사람(viewer)"
  medication ||--o{ medication_schedule : "스케줄"
  medication_schedule ||--o{ schedule_time : "시각들"
  medication_schedule ||--o{ intake_record : "회차별 기록"
```
- 처음부터 약과 복용 기록에 `user_id`를 둬요. 지금은 로그인한 나 혼자 쓰지만, 이게 없으면 나중에 사용자를 나눌 때 모든 테이블을 고쳐야 해요.
- 가족 공유는 `share_permission`(주인, 보는 사람, 권한) 테이블 **하나 추가**로 해결돼요. 약·기록 테이블은 손대지 않아요.
  - 조회할 때: "내 ID이거나, 나에게 공유해 준 사람의 ID"인 기록만 보여주면 끝(아래 따라치기 쿼리).
- `intake_record.user_id`는 `schedule → medication → user`로 거슬러 가면 알 수 있어서 엄밀히는 **중복**이에요. 그래도 둔 이유: 달력·통계·권한 확인이 전부 "사용자 + 기간"으로 조회해서, 조인 세 번 없이 바로 거를 수 있게요. 이런 걸 **의도적인 비정규화**라고 해요. 중복을 둘 땐 이유를 적어 두는 게 규칙이에요.

## 원리 3: 판별 유니온을 테이블로 (세 가지 방법)
2단계에서 만든 타입:
```ts
type DoseSchedule =
  | { kind: 'DAILY'; times: string[] }
  | { kind: 'WEEKLY'; days: number[]; time: string }
  | { kind: 'INTERVAL'; everyHours: number };
```
| 방법 | 모양 | 장점 | 단점 |
|---|---|---|---|
| A. 한 테이블 + NULL 허용 + CHECK | `kind`, `every_hours` 등을 한 테이블에, 해당 없는 칸은 NULL | 단순, 조인 없음 | 배열(`times`)은 못 담음 |
| B. 부모 + 자식 테이블 | 공통은 `medication_schedule`, 배열은 `schedule_time` 행으로 펼침 | 정규형, 시각별로 조회·알림 계산 쉬움 | 조인 필요 |
| C. JSONB 컬럼 | `{"kind":"DAILY","times":["08:00"]}` 통째로 | TS 모양 그대로 | DB가 내용 검증 못 함, 통계 쿼리 어려움 |

예시는 **A + B 섞어서** 썼어요: 종류·간격은 부모 테이블(A), 시각 목록은 자식 테이블(B). 알림(8단계)과 통계(6단계)가 "몇 시에 먹어야 하나"를 행 단위로 읽어야 해서요.

## 해설: TS 타입 ↔ 테이블 대조표
| TS (`shared/src`) | PostgreSQL | 메모 |
|---|---|---|
| `id: number` | `bigint GENERATED ALWAYS AS IDENTITY` | Oracle 시퀀스 대신. JS number는 2^53까지라 실제로 충분 |
| `userId` (camelCase) | `user_id` (snake_case) | 이름 변환은 6단계 JPA·JSON 직렬화가 처리 |
| `doseMg: number` | `numeric(8,2)` | 소수 용량(0.5mg) 대비. 정수만 쓸 거면 `integer` |
| `memo?: string` | `text` (NULL 허용) | `?` 선택 속성 = NULL 허용 |
| `createdAt: string` (ISO) | `timestamptz` | 시간대 포함 시각. JSON에선 ISO 문자열로 주고받음 |
| `startDate: string` ('2026-12-30') | `date` | 날짜만 |
| `'TAKEN' \| 'SKIPPED' \| 'MISSED'` | `varchar` + `CHECK (status IN (...))` | PG `ENUM` 타입도 있지만 값 추가·삭제가 번거로워 CHECK로 |
| `times: string[]` | 자식 테이블 `schedule_time` | 원리 3의 B |
| "TAKEN이면 takenAt 필수" (판별 유니온) | `CHECK ((status='TAKEN') = (taken_at IS NOT NULL))` | 타입 규칙을 DB 제약으로도 한 번 더 |

> 대조표에서 **이름·타입·필수 여부가 다른 곳**을 찾으면, 그게 6단계에서 DTO·엔티티 변환 코드를 짤 곳이에요.

## 따라치기
### 1) dbdiagram.io로 ERD 그리기
1. https://dbdiagram.io 접속 → **Go to App** (로그인 없이도 그려져요. 저장·공유하려면 무료 가입)
2. 왼쪽 편집기 내용을 지우고 [`erd-example.dbml`](erd-example.dbml)을 붙여 넣기 → 오른쪽에 ERD가 그려짐
3. 표를 드래그해서 보기 좋게 배치 → **Export → PNG**
4. 내 버전은 `design/erd.dbml`(텍스트 원본), `design/erd.png`로 저장

DBML 읽는 법:
```
Table medication {
  id bigint [pk, increment]                    // 기본키, 자동 증가
  user_id bigint [not null, ref: > app_user.id] // > = "여러 개가 하나를 가리킴" (N:1 외래키)
  memo text                                     // 옵션 없으면 NULL 허용
}
```

### 2) 실제 DB에 만들기
1단계 compose의 PostgreSQL이 떠 있어야 해요(`docker compose up -d`, Docker Desktop 실행 중).
[`schema-example.sql`](schema-example.sql)을 `design/schema.sql`로 복사한 뒤 저장소 루트에서:
```bash
# 컨테이너 안의 psql에 파일 내용을 흘려 넣기 (-i: 표준입력 연결)
docker exec -i pill-postgres psql -U pill -d pillcare < design/schema.sql
# 예시 데이터 넣기
docker exec -i pill-postgres psql -U pill -d pillcare < docs/3-design/seed-example.sql
# 달력용 집계 + 공유 조회 쿼리 실행
docker exec -i pill-postgres psql -U pill -d pillcare < docs/3-design/query-example.sql
```
기대 결과(앞부분):
```
    day     | taken | total | rate
------------+-------+-------+------
 2026-12-30 |     1 |     2 |   50
 2026-12-31 |     1 |     1 |  100
```
> `-U pill -d pillcare`는 `.env`의 `POSTGRES_USER`, `POSTGRES_DB` 값이에요. 바꿨다면 맞춰서.
> `schema.sql` 맨 위의 `DROP TABLE`은 몇 번이고 다시 실행하려고 넣은 실습용이에요. 데이터가 전부 지워져요.

### 3) 제약 조건이 막아 주는지 확인
```bash
docker exec -it pill-postgres psql -U pill -d pillcare
```
```sql
-- TAKEN인데 먹은 시각이 없음 → 막혀야 정상
INSERT INTO intake_record (user_id, schedule_id, scheduled_at, status)
VALUES (1, 1, '2026-12-31 20:00+09', 'TAKEN');
-- ERROR:  new row for relation "intake_record" violates check constraint "intake_record_check"

-- INTERVAL인데 간격이 없음 → 막혀야 정상
INSERT INTO medication_schedule (medication_id, kind, start_date) VALUES (1, 'INTERVAL', '2026-12-30');
-- ERROR:  ... violates check constraint "medication_schedule_check"
\q
```
TS 타입이 컴파일 때 막던 실수를, DB는 저장할 때 한 번 더 막아요. 웹·앱·외부 도구 어디서 넣어도 막힌다는 게 차이예요.

### 4) DBeaver로 자동 ERD 보기
1. DBeaver에서 1단계 때 만든 `pillcare` 연결 → `Schemas > public` 새로고침(F5)
2. `public` 오른쪽 클릭 → **View Diagram** (또는 테이블 하나 열고 아래 **ER Diagram** 탭)
3. 내가 dbdiagram에 그린 그림과 실제 DB가 같은지 비교

## 직접 해보기: 내 화면이 예시 테이블에 다 담기는지 확인하기

### 어떤 상황인가요
모듈 ①에서 그린 화면 4장(S02, S04, S05, S06)에는 여러 데이터가 보이고 입력돼요. 예시 스키마(`schema-example.sql`)는 제가 미리 짐작해서 만든 거라, **내 화면과 딱 맞는지는 아직 몰라요.**
그래서 화면 데이터를 한 줄씩 짚으면서 "이건 어느 테이블, 어느 컬럼에 들어가나?"를 표로 맞춰 보는 게 과제예요. 빈 곳이 나오면 테이블을 고치고요.

### 완성하면 이런 모양이에요 (S02 예시)
`design/screens.md` 맨 아래에 붙는 **화면 데이터 → 테이블 매핑표**예요.

| 화면 | 데이터 | 저장 / 계산 | 어디에? (테이블.컬럼 또는 계산 방법) |
|---|---|---|---|
| S02 | 약 이름 | 저장 | `medication.name` |
| S02 | 먹을 시각 | 저장 | `schedule_time.time_of_day` |
| S02 | 식전/식후 | 저장 | `medication_schedule.meal_timing` |
| S02 | 상태(먹음/건너뜀) | 저장 | `intake_record.status` (기록이 없으면 "아직") |
| S02 | 3개 중 1개 먹음 | 계산 | 오늘 `intake_record`에서 TAKEN 개수 ÷ 오늘 먹을 개수 |

### 시작 틀
아래를 `design/screens.md` 맨 아래에 붙이고 `?`를 채워요. 줄은 내 화면에 맞게 늘려요.
```markdown
## 화면 데이터 → 테이블 매핑
| 화면 | 데이터 | 저장 / 계산 | 어디에? |
|---|---|---|---|
| S02 | 약 이름 | 저장 | medication.name |
| S02 | 용량 | ? | ? |
| S04 | 스케줄 종류(매일/요일/N시간) | ? | ? |
| S04 | 요일 체크 | ? | ? |
| S04 | 시작일·종료일 | ? | ? |
| S05 | 날짜별 색 | ? | ? |
| S06 | 실제 먹은 시각 | ? | ? |

## 담을 곳이 없던 데이터와 고친 내용
- (없으면 "없음")
```

### 순서 (한 칸씩)
1. 예시 스키마를 내 폴더로 복사해서 실행해요. 여기서부터는 **`design/schema.sql`이 내 것**이에요.
   ```bash
   cp docs/3-design/schema-example.sql design/schema.sql
   docker exec -i pill-postgres psql -U pill -d pillcare < design/schema.sql
   ```
2. DBeaver에서 테이블 목록을 열어 두고(따라치기 4), 시작 틀의 `?`를 위에서부터 채워요. 데이터 하나마다 테이블을 눈으로 훑으면서 "이 컬럼이구나"를 찾으면 돼요.
3. 모듈 ①의 내 표에 있는데 시작 틀에 없는 데이터도 줄을 추가해서 채워요.
4. **어디에도 담을 곳이 없는 데이터**가 나오면 `design/schema.sql`에 컬럼이나 테이블을 추가하고, "담을 곳이 없던 데이터" 칸에 한 줄 적어요. 고친 뒤 1번의 `docker exec` 명령을 다시 실행해서 에러가 없는지 봐요.
5. 2단계에서 `DoseSchedule`에 종류를 더 만들었다면(예: `AS_NEEDED` 필요할 때만) 그것도 담을 수 있게 고쳐요.
6. 모듈 ①의 "그리면서 생긴 질문"에 테이블 기준으로 답을 한 줄씩 달아요.
7. 마지막으로 `design/erd.dbml`도 바뀐 내용으로 고치고 dbdiagram에서 PNG를 다시 내보내요.

### 힌트 (막히면 펼쳐 보세요)
<details><summary>"저장"과 "계산"이 헷갈려요</summary>

기록을 고치면 같이 바뀌어야 하는 값이면 **계산**이에요. 달성률, "N개 중 M개", 달력 색이 그래요. 사람이 입력하거나 그 순간에 일어난 사실(먹은 시각, 약 이름)이면 **저장**이에요.
</details>

<details><summary>요일 체크는 어디에 들어가요?</summary>

`schedule_time` 테이블에 **요일 하나당 한 줄**로 들어가요. 월·목 09:00이면 `(weekday=1, 09:00)`, `(weekday=4, 09:00)` 두 줄. 매일이면 `weekday`가 NULL이에요. `seed-example.sql`의 비타민D를 보면 똑같이 들어가 있어요.
</details>

<details><summary>아침엔 식전, 저녁엔 식후로 먹는 약은요?</summary>

식전/식후는 `medication_schedule.meal_timing`에 있어요. 약 하나에 **스케줄을 두 개** 만들면 돼요(아침 스케줄은 식전, 저녁 스케줄은 식후). 테이블은 고칠 필요 없어요.
</details>

<details><summary>AS_NEEDED(필요할 때만)를 추가하려면?</summary>

`medication_schedule.kind`의 CHECK 목록에 `'AS_NEEDED'`를 추가해요. 정해진 시각이 없으니 `schedule_time` 줄은 안 만들어요. 복용 기록은 먹을 때마다 `intake_record`에 `scheduled_at` = 먹은 시각, `status` = TAKEN으로 넣으면 돼요.
</details>

<details><summary>컬럼을 추가했는데 seed-example.sql이 에러가 나요</summary>

새 컬럼에 `NOT NULL`을 붙였는데 seed가 그 값을 안 넣어서 그래요. 기본값(`DEFAULT ...`)을 주거나 NULL을 허용하면 돼요.
</details>

### 다 됐는지 확인하는 방법
- [ ] 매핑표에 `?`가 하나도 없다
- [ ] 아래 두 명령이 에러 없이 끝난다 (내 스키마로 다시 만들고 예시 데이터 넣기)
  ```bash
  docker exec -i pill-postgres psql -U pill -d pillcare < design/schema.sql
  docker exec -i pill-postgres psql -U pill -d pillcare < docs/3-design/seed-example.sql
  ```
  컬럼 이름을 바꿨다면 seed도 내 것으로 복사(`design/seed.sql`)해서 맞춰요.
- [ ] dbdiagram 그림과 DBeaver ER 다이어그램이 같은 모양이다

## 단계 점검: S02 화면을 띄우는 조회를 말로 설명하기

### 어떤 상황인가요
엄마가 **2026-12-31(목) 아침**에 앱을 열었어요. S02에 "오늘 먹을 약 3개"가 시간순으로 떠야 해요. 이 목록을 DB에서 꺼내려면 어떤 테이블을 어떤 조건으로 봐야 할지, **자료를 덮고** 학습 기록에 적어 보는 게 점검이에요. SQL이 아니라 말로 적어도 충분해요.

### 기대하는 결과
```
 time_of_day |  name   | meal_timing | status
-------------+---------+-------------+--------
 08:00       | 혈압약  | AFTER_MEAL  | TAKEN
 09:00       | 비타민D | ANYTIME     | 아직
 20:00       | 혈압약  | AFTER_MEAL  | 아직
```

### 시작 틀 (빈칸 채우기)
```markdown
- 출발 테이블: ____ (사용자 1의 약)
- 이어 붙일 테이블: ____ → ____ (스케줄과 그 시각들)
- 조건 1. 기간: 스케줄의 ____ 가 오늘 이전이고, ____ 가 없거나 오늘 이후
- 조건 2. 요일: schedule_time.weekday 가 ____ 이거나 ____
- 상태: ____ 테이블을 "있으면 붙이고 없으면 '아직'"으로 연결 (어떤 JOIN?)
- 정렬: ____ 순서
```

### 힌트 (막히면 펼쳐 보세요)
<details><summary>비타민D는 왜 목요일에 나와요?</summary>

비타민D는 `weekday`가 1(월), 4(목)인 줄만 있어요. 12/31은 목요일(4)이라 나오고, 혈압약은 `weekday`가 NULL(매일)이라 늘 나와요.
</details>

<details><summary>"있으면 붙이고 없으면 아직"은 어떤 JOIN이에요?</summary>

`LEFT JOIN`이에요. 아직 기록이 없는 회차도 목록에는 나와야 하니까요. 기록이 없으면 `status`가 NULL이라 `coalesce(status, '아직')`로 바꿔 보여 줘요.
</details>

<details><summary>날짜와 시각을 합쳐 기록과 비교하려면?</summary>

`intake_record.scheduled_at`은 시간대가 있는 시각이에요. 오늘 날짜와 `schedule_time.time_of_day`를 더하면(`date '2026-12-31' + t.time_of_day`) "12/31 08:00"이 되고, 거기에 `AT TIME ZONE 'Asia/Seoul'`을 붙이면 한국 시간 기준 시각이 돼요. 이걸 LEFT JOIN 조건에 넣어요.
</details>

### 다 됐는지 확인하는 방법
- [ ] 시작 틀의 빈칸을 자료 없이 채웠다
- [ ] (선택) 빈칸 틀을 SQL로 옮겨 실행했을 때 기대 결과와 같은 3줄이 나온다. 다르면 무엇을 빠뜨렸는지 학습 기록에 적는다 (막히면 내 SQL을 붙여서 물어보세요)

## 자주 막히는 곳
- **`relation "user" ...` 문법 에러**: `user`는 PostgreSQL 예약어예요. 그래서 `app_user`.
- **`No such container: pill-postgres`**: 컨테이너가 안 떠 있어요. 저장소 루트에서 `docker compose up -d`, 그리고 `docker ps`로 이름 확인.
- **`password authentication failed` / `database "pillcare" does not exist`**: `.env`의 값과 명령의 `-U`, `-d`가 달라요.
- **한글이 깨짐**: SQL 파일을 UTF-8로 저장했는지 확인(VS Code 오른쪽 아래 인코딩 표시).
- **`UNIQUE NULLS NOT DISTINCT` 문법 에러**: PostgreSQL 15 이상 문법이에요. 1단계 compose는 18이라 괜찮아요.

## 체크포인트
- [ ] `design/erd.dbml`·`erd.png`가 있고, 7개 관계선을 말로 설명할 수 있다
- [ ] `design/schema.sql`이 내 DB에서 에러 없이 실행되고, 예시 쿼리가 결과를 낸다
- [ ] `intake_record.user_id`가 중복인데도 둔 이유를 말할 수 있다
- [ ] 가족 공유를 추가할 때 **어떤 테이블은 안 바뀌는지** 말할 수 있다
- [ ] 커밋: `docs(design): ERD와 스키마`

## 사용 버전과 링크 (2026-12-18 확인)
- 예시 SQL은 PostgreSQL 16에서 실행·제약 위반까지 확인했고, 쓴 문법은 18에서도 같아요. DBML은 `@dbml/cli` 13.1.1로 문법 검사(`dbml2sql`)를 통과했어요.
- PostgreSQL 18 CREATE TABLE: https://www.postgresql.org/docs/18/sql-createtable.html
- PostgreSQL Identity 컬럼: https://www.postgresql.org/docs/18/ddl-identity-columns.html
- DBML 문법: https://dbml.dbdiagram.io/docs/
- dbdiagram 관계 표기: https://docs.dbdiagram.io/relationships
- DBeaver ER Diagrams: https://dbeaver.com/docs/dbeaver/ER-Diagrams/
- 영상: 아직 확인한 무료 영상이 없어요. 찾으면 추가할게요.

## 학습 기록 틀
- **저장 파일**: `docs/study-log/3-design.md`
- **파일 안 제목**: `### ② DB 설계 (ERD)`
- 커밋 메시지 예: `docs: 3단계 ② 학습 기록`
```markdown
### ② DB 설계 (ERD)
- 화면 데이터와 테이블 모양이 다른 이유 (내 말로):
- 예시 스키마에서 바꾼 것과 이유:
- DoseSchedule 저장 방법으로 고른 것과 이유:
- 단계 점검: S02 화면을 띄우는 조회 (빈칸 틀 답, 처음에 빠뜨린 조건):
- 막혔던 점과 해결:
```
