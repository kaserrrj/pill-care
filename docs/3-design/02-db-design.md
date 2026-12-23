# 모듈 ② DB 설계 (ERD)

## 목표
- 모듈 ①의 "화면별 데이터 목록"에서 **테이블과 관계**를 뽑아 ERD로 그린다
- 2단계 TS 타입(`shared/src`)과 테이블을 **대조표**로 맞추고, 다른 점을 설명할 수 있다
- 확장성 포인트: 모든 데이터에 **사용자 ID**, 가족 공유는 **별도 권한 테이블**
- 12/22에 확정한 `design/schema.sql`을 1단계에서 띄운 PostgreSQL에 **실제로 만들고** 조회해 본다
- 공통 컬럼, 플래그 삭제, 변경 이력처럼 **실무 테이블에 늘 붙는 것**이 왜 필요한지 설명할 수 있다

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
  app_user ||--|| user_setting : "설정 1줄"
  app_user ||--o{ medication : "가진다"
  app_user ||--o{ prescription : "처방 묶음"
  prescription |o--o{ medication : "묶음 (없어도 됨)"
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

## 원리 4: 공통 컬럼, 플래그 삭제, 변경 이력
확정 설계는 모든 테이블에 아래 **공통 6컬럼**을 붙였어요.

| 컬럼 | 뜻 | 누가 채우나 |
|---|---|---|
| `created_at`, `created_by` | 입력 시각, 입력한 사용자 | 백엔드 공통 코드 (6단계 JPA Auditing) |
| `updated_at`, `updated_by` | 수정 시각, 수정한 사용자 | 〃 |
| `deleted_at`, `deleted_by` | 삭제 시각, 삭제한 사용자 | 〃 (삭제 = 이 두 칸 채우기) |

```mermaid
flowchart LR
  A["S04 삭제 버튼"] --> B["UPDATE medication<br/>SET deleted_at = now()"]
  B --> C["약 목록·오늘 화면<br/>WHERE deleted_at IS NULL → 안 보임"]
  B --> D["달력·날짜 상세·통계<br/>약의 deleted_at은 안 따짐 → 지난 기록 그대로"]
```
- **플래그 삭제**: `DELETE`를 쓰면 그 약의 지난 복용 기록까지 같이 사라져서 12/30 달성률이 나중에 바뀌어요. 그래서 줄은 남기고 `deleted_at`만 채워요(회사 시스템의 `DEL_YN`과 같은 생각).
- **유니크와 충돌**: "먹음"을 되돌리면(플래그 삭제) 같은 회차를 다시 체크할 때 새 줄이 들어가야 해요. 그냥 `UNIQUE`면 삭제된 줄 때문에 막혀요. 그래서 **살아 있는 줄끼리만** 검사하는 부분 유니크 인덱스를 써요.
  ```sql
  CREATE UNIQUE INDEX uq_intake_dose ON intake_record (schedule_id, scheduled_at) WHERE deleted_at IS NULL;
  ```
- **변경 이력** `change_history`: 누가 언제 무엇을 바꿨는지 바뀌기 전·후 값(JSON)을 남겨요. DB 트리거 대신 백엔드 공통 코드가 넣기로 했어요. 이력은 FK 없이 `user_id`(데이터 주인)만 둬서, 탈퇴할 때 그 사람 이력을 한 번에 지울 수 있게 했어요.

## 해설: TS 타입 ↔ 테이블 대조표
| TS (`shared/src`) | PostgreSQL | 메모 |
|---|---|---|
| `id: number` | `bigint GENERATED ALWAYS AS IDENTITY` | Oracle 시퀀스 대신. JS number는 2^53까지라 실제로 충분 |
| `userId` (camelCase) | `user_id` (snake_case) | 이름 변환은 6단계 JPA·JSON 직렬화가 처리 |
| `strength?: string` ('5mg', '25mcg') | `varchar(30)` (NULL 허용) | 단위가 mg, mcg, IU로 여러 가지라 숫자 대신 글자 |
| `itemSeq?: string` | `varchar(20)` (NULL 허용) | 식약처 품목기준코드. 직접 친 약이면 비어요 |
| `doseQty: number` (MedicationSchedule) | `numeric(4,1)` | 한 번에 몇 정. 0.5정 대비 소수 한 자리 |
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
2. 왼쪽 편집기 내용을 지우고 확정본 [`design/erd.dbml`](../../design/erd.dbml)을 붙여 넣기 → 오른쪽에 ERD가 그려짐
3. 표를 드래그해서 보기 좋게 배치 → **Export → PNG**
4. 정리한 그림은 [`design/erd.png`](../../design/erd.png)에도 있어요. 내가 바꿔 보고 싶은 게 있으면 `design/practice.md`에 적어요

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
확정본 [`design/schema.sql`](../../design/schema.sql)을 저장소 루트에서 실행해요:
```bash
# 컨테이너 안의 psql에 파일 내용을 흘려 넣기 (-i: 표준입력 연결)
docker exec -i pill-postgres psql -U pill -d pillcare < design/schema.sql
# 예시 데이터 넣기
docker exec -i pill-postgres psql -U pill -d pillcare < design/seed.sql
# 달력용 집계 + 공유 조회 쿼리 실행
docker exec -i pill-postgres psql -U pill -d pillcare < docs/3-design/query-example.sql
```
기대 결과(앞부분):
```
    day     | taken | total | rate
------------+-------+-------+------
 2026-12-21 |     2 |     2 |  100
 2026-12-30 |     3 |     5 |   60
 2026-12-31 |     1 |     2 |   50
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

## 직접 해보기: 화면 데이터 → 테이블 매핑

### 문제
모듈 ①의 화면 데이터가 확정 스키마(`design/schema.sql`)의 **어느 테이블, 어느 컬럼**에 들어가는지 표로 채우세요. 담을 곳이 없으면 고칠 내용을 적어요.

### 완성 예시 (S02 일부)
| 화면 | 데이터 | 저장/계산 | 어디에? |
|---|---|---|---|
| S02 | 약 이름 | 저장 | `medication.name` |
| S02 | 3개 중 1개 먹음 | 계산 | 오늘 `intake_record`의 TAKEN 수 ÷ 오늘 먹을 수 |

### 시작 틀 (`design/practice.md` 맨 아래)
```markdown
## 화면 데이터 → 테이블 매핑
| 화면 | 데이터 | 저장/계산 | 어디에? |
|---|---|---|---|
| S02 | 함량 | ? | ? |
| S02 | 한 번에 몇 정 | ? | ? |
| S02 | 먹을 시각 | ? | ? |
| S02 | 식전/식후 | ? | ? |
| S02 | 상태 | ? | ? |
| S04 | 스케줄 종류 | ? | ? |
| S04 | 요일 | ? | ? |
| S04 | N시간 | ? | ? |
| S04 | 시작일·종료일 | ? | ? |
| S05 | 날짜별 색 | ? | ? |
| S06 | 실제 먹은 시각 | ? | ? |

## 담을 곳이 없던 데이터와 고친 내용
- 
```

### 순서
1. 확정 스키마를 실행 (따라치기 2를 했으면 건너뛰기)
   ```bash
   docker exec -i pill-postgres psql -U pill -d pillcare < design/schema.sql
   ```
2. DBeaver에서 테이블을 보며 `?` 채우기
3. 모듈 ① 표에만 있는 데이터도 줄 추가
4. 담을 곳이 없으면 `practice.md`에 고칠 내용 적기 (확정본을 바꿀 땐 말해 주세요. 4·6단계가 같이 바뀌어요)

### 힌트
<details><summary>저장 vs 계산</summary>

기록을 고치면 따라 바뀌어야 하는 값은 계산이에요.
</details>

<details><summary>요일은 어디에?</summary>

`design/seed.sql`에서 비타민D가 어떻게 들어갔는지 보세요.
</details>

<details><summary>아침 식전, 저녁 식후인 약은?</summary>

식전/식후가 어느 테이블에 있는지 보면, 테이블을 안 고치고도 담을 수 있어요.
</details>


### 답 (다 해 본 뒤에 펼치기)
<details><summary>매핑표 답</summary>

| 화면 | 데이터 | 저장/계산 | 어디에? |
|---|---|---|---|
| S02 | 함량 | 저장 | `medication.strength` |
| S02 | 한 번에 몇 정 | 저장 | `medication_schedule.dose_qty` |
| S02 | 먹을 시각 | 저장 | `schedule_time.time_of_day` |
| S02 | 식전/식후 | 저장 | `medication_schedule.meal_timing` |
| S02 | 상태 | 저장 | `intake_record.status` (기록 없으면 "아직") |
| S04 | 스케줄 종류 | 저장 | `medication_schedule.kind` |
| S04 | 요일 | 저장 | `schedule_time.weekday` (요일 하나당 한 줄, 매일이면 NULL) |
| S04 | N시간 | 저장 | `medication_schedule.every_hours` |
| S04 | 시작일·종료일 | 저장 | `medication_schedule.start_date`, `end_date` (처방 기간으로 계산한 값) |
| S05 | 날짜별 색 | 계산 | 날짜별 TAKEN 수 ÷ 전체 수 (`query-example.sql` 첫 쿼리) |
| S06 | 실제 먹은 시각 | 저장 | `intake_record.taken_at` |

- 아침 식전·저녁 식후인 약: 약 하나에 스케줄 두 개. 테이블 수정 없음.
- 설정 화면의 기본 식사 시각·재알림 간격은 `user_setting`에 있어요.
- 확정 화면 기준으로는 담을 곳이 없는 데이터가 없어요. 내 화면에 다른 데이터(예: 남은 알약 수)가 있으면 컬럼을 추가해야 해요.
</details>

### 확인
- [ ] 표에 `?`가 없다
- [ ] 아래 두 명령이 에러 없이 끝난다
  ```bash
  docker exec -i pill-postgres psql -U pill -d pillcare < design/schema.sql
  docker exec -i pill-postgres psql -U pill -d pillcare < design/seed.sql
  ```
- [ ] dbdiagram 그림과 DBeaver ER 다이어그램이 같다

## 단계 점검: S02 목록 꺼내기 (자료 없이)

### 문제
사용자 1이 **2026-12-31(목)**에 S02를 열었어요. 아래 결과가 나오게 조회 방법을 적으세요. 말로 적어도 되고 SQL로 적어도 돼요. 예시 데이터(`design/seed.sql`)가 들어 있는 DB 기준이에요.

```
 time_of_day |  name   | meal_timing | status
-------------+---------+-------------+--------
 07:30:00    | 위장약  | BEFORE_MEAL | SKIPPED
 08:00:00    | 혈압약  | AFTER_MEAL  | TAKEN
 09:00:00    | 비타민D | ANYTIME     | 아직
 12:30:00    | 위장약  | BEFORE_MEAL | 아직
 18:30:00    | 위장약  | BEFORE_MEAL | 아직
 21:00:00    | 혈압약  | AFTER_MEAL  | 아직
```

### 시작 틀
```markdown
- 출발 테이블: ____
- 이어 붙일 테이블: ____ → ____
- 조건 1 (기간): ____
- 조건 2 (요일): ____
- 조건 3 (삭제): ____
- 상태: ____ 를 ____ JOIN, 없으면 '아직'
- 정렬: ____
```

### 힌트
<details><summary>비타민D는 왜 나와요?</summary>

12/31은 목요일(4)이에요. 비타민D의 `schedule_time` 줄을 보세요.
</details>

<details><summary>기록이 없는 회차도 나오려면?</summary>

기록이 없어도 줄이 남는 JOIN이 필요해요. NULL을 '아직'으로 바꾸는 함수도요.
</details>

<details><summary>혈압약 20:00이 안 나오고 21:00이 나와요</summary>

혈압약은 12/31부터 새 일정(21:00)이에요. 옛 일정의 `end_date`를 보세요.
</details>

<details><summary>삭제한 것은 어떻게 빼요?</summary>

약·일정·시각은 `deleted_at IS NULL`인 것만. 되돌린 기록도 빼야 하니 LEFT JOIN 조건에 `r.deleted_at IS NULL`을 넣어요(WHERE에 넣으면 기록 없는 줄까지 사라져요).
</details>

<details><summary>날짜와 시각을 합쳐 기록과 비교하려면?</summary>

`date '2026-12-31' + t.time_of_day` 에 `AT TIME ZONE 'Asia/Seoul'` 을 붙이면 `scheduled_at`과 비교할 수 있어요.
</details>

### 답 (다 해 본 뒤에 펼치기)
<details><summary>빈칸 답</summary>

- 출발 테이블: `medication` (user_id = 1)
- 이어 붙일 테이블: `medication_schedule` → `schedule_time`
- 조건 1 (기간): `start_date <= 12/31` 이고 `end_date`가 NULL이거나 `>= 12/31`
- 조건 2 (요일): `weekday`가 NULL(매일)이거나 12/31의 요일(4)
- 조건 3 (삭제): 약·일정·시각의 `deleted_at IS NULL` (오늘 화면이라 삭제한 약은 빼요)
- 상태: `intake_record`를 LEFT JOIN (같은 스케줄 + 같은 시각 + 되돌리지 않은 기록), 없으면 '아직'
- 정렬: `time_of_day`
</details>

<details><summary>SQL 답 (PostgreSQL에서 실행해 위 결과 확인함)</summary>

```sql
SELECT t.time_of_day, m.name, s.meal_timing,
       coalesce(r.status, '아직') AS status
FROM medication m
JOIN medication_schedule s ON s.medication_id = m.id
JOIN schedule_time t       ON t.schedule_id = s.id
LEFT JOIN intake_record r  ON r.schedule_id = s.id
                          AND r.scheduled_at = (date '2026-12-31' + t.time_of_day) AT TIME ZONE 'Asia/Seoul'
                          AND r.deleted_at IS NULL
WHERE m.user_id = 1
  AND m.deleted_at IS NULL AND s.deleted_at IS NULL AND t.deleted_at IS NULL
  AND s.start_date <= date '2026-12-31'
  AND (s.end_date IS NULL OR s.end_date >= date '2026-12-31')
  AND (t.weekday IS NULL OR t.weekday = extract(dow FROM date '2026-12-31'))
ORDER BY t.time_of_day;
```
</details>

### 확인
- [ ] 빈칸을 자료 없이 채웠다
- [ ] 답과 비교해서 처음에 빠뜨린 조건을 학습 기록에 적었다

## 자주 막히는 곳
- **`relation "user" ...` 문법 에러**: `user`는 PostgreSQL 예약어예요. 그래서 `app_user`.
- **`No such container: pill-postgres`**: 컨테이너가 안 떠 있어요. 저장소 루트에서 `docker compose up -d`, 그리고 `docker ps`로 이름 확인.
- **`password authentication failed` / `database "pillcare" does not exist`**: `.env`의 값과 명령의 `-U`, `-d`가 달라요.
- **한글이 깨짐**: SQL 파일을 UTF-8로 저장했는지 확인(VS Code 오른쪽 아래 인코딩 표시).
- **`NULLS NOT DISTINCT` 문법 에러**: PostgreSQL 15 이상 문법이에요. 1단계 compose는 18이라 괜찮아요.
- **삭제했는데 화면에 계속 보임**: 조회에 `deleted_at IS NULL`을 빠뜨렸어요. 반대로 달력에서 지난 기록이 사라지면 약의 `deleted_at`까지 걸러서 그래요.

## 체크포인트
- [ ] 확정 ERD(`design/erd.png`)의 관계선 10개를 말로 설명할 수 있다
- [ ] `design/schema.sql`이 내 DB에서 에러 없이 실행되고, `design/check.sql`이 화면 숫자(60%, 6줄, 3/7일)를 낸다
- [ ] DELETE 대신 플래그로 지우는 이유와, 그래서 유니크를 부분 인덱스로 바꾼 이유를 말할 수 있다
- [ ] `intake_record.user_id`가 중복인데도 둔 이유를 말할 수 있다
- [ ] 가족 공유를 추가할 때 **어떤 테이블은 안 바뀌는지** 말할 수 있다
- [ ] 커밋: `docs(design): 매핑 연습과 단계 점검`

## 사용 버전과 링크 (2026-12-22 확인)
- `design/`의 SQL은 PostgreSQL 16에서 실행·제약 위반·부분 유니크까지 확인했고, 쓴 문법은 18에서도 같아요. DBML은 `@dbml/cli` 13.1.1로 문법 검사(`dbml2sql`)를 통과했어요.
- PostgreSQL 부분 인덱스: https://www.postgresql.org/docs/18/indexes-partial.html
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
- 확정 스키마에서 처음엔 이해 안 됐던 것과 이해한 내용:
- DoseSchedule 저장 방법으로 고른 것과 이유:
- 단계 점검: S02 목록 꺼내기 (내 답, 처음에 빠뜨린 조건):
- 막혔던 점과 해결:
```
