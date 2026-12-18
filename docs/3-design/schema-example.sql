-- 약 복용 관리 앱 스키마 예시 (PostgreSQL)
-- 실행: docker exec -i pill-postgres psql -U pill -d pillcare < design/schema.sql
-- 다시 만들 때 편하도록 지우고 시작 (실습용. 운영 DB에서는 절대 이렇게 하지 않아요)
DROP TABLE IF EXISTS intake_record, schedule_time, medication_schedule,
  medication, share_permission, app_user CASCADE;

-- 1) 사용자: user는 PostgreSQL 예약어라 app_user로
CREATE TABLE app_user (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, -- 자동 증가 (Oracle 시퀀스 역할)
  email       varchar(255) NOT NULL UNIQUE,
  nickname    varchar(50)  NOT NULL,
  created_at  timestamptz  NOT NULL DEFAULT now()              -- 시간대 포함 시각
);

-- 2) 공유 권한: "owner의 기록을 viewer가 볼 수 있다" (가족 공유 대비)
CREATE TABLE share_permission (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_user_id  bigint NOT NULL REFERENCES app_user(id) ON DELETE CASCADE,
  viewer_user_id bigint NOT NULL REFERENCES app_user(id) ON DELETE CASCADE,
  role           varchar(10) NOT NULL DEFAULT 'VIEW' CHECK (role IN ('VIEW', 'EDIT')),
  created_at     timestamptz NOT NULL DEFAULT now(),
  UNIQUE (owner_user_id, viewer_user_id),          -- 같은 사람에게 두 번 권한 X
  CHECK (owner_user_id <> viewer_user_id)          -- 나에게 나를 공유 X
);

-- 3) 약: TS Medication
CREATE TABLE medication (
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id    bigint NOT NULL REFERENCES app_user(id) ON DELETE CASCADE, -- 처음부터 사용자 ID
  name       varchar(200) NOT NULL,
  dose_mg    numeric(8,2) NOT NULL CHECK (dose_mg > 0),
  memo       text,                                  -- TS의 memo?: 선택 → NULL 허용
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 4) 복용 스케줄: TS MedicationSchedule + DoseSchedule(판별 유니온)
CREATE TABLE medication_schedule (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  medication_id bigint NOT NULL REFERENCES medication(id) ON DELETE CASCADE,
  kind          varchar(10) NOT NULL CHECK (kind IN ('DAILY', 'WEEKLY', 'INTERVAL')), -- 판별 필드
  meal_timing   varchar(15) NOT NULL DEFAULT 'ANYTIME'
                CHECK (meal_timing IN ('BEFORE_MEAL', 'AFTER_MEAL', 'ANYTIME')),
  every_hours   smallint CHECK (every_hours BETWEEN 1 AND 24), -- INTERVAL일 때만
  start_date    date NOT NULL,
  end_date      date,                                           -- 없으면 계속
  CHECK ((kind = 'INTERVAL') = (every_hours IS NOT NULL)),      -- INTERVAL ⇔ every_hours 있음
  CHECK (end_date IS NULL OR end_date >= start_date)
);

-- 5) 스케줄의 시각들: DAILY의 times[], WEEKLY의 days[] × time 을 행으로 펼침
CREATE TABLE schedule_time (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  schedule_id bigint NOT NULL REFERENCES medication_schedule(id) ON DELETE CASCADE,
  weekday     smallint CHECK (weekday BETWEEN 0 AND 6), -- DAILY면 NULL, WEEKLY면 0=일~6=토
  time_of_day time NOT NULL,
  UNIQUE NULLS NOT DISTINCT (schedule_id, weekday, time_of_day) -- NULL끼리도 중복으로 봄 (PG 15+)
);

-- 6) 복용 기록: TS IntakeRecord
CREATE TABLE intake_record (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id       bigint NOT NULL REFERENCES app_user(id) ON DELETE CASCADE, -- 조회·권한 확인용
  schedule_id   bigint NOT NULL REFERENCES medication_schedule(id) ON DELETE CASCADE,
  scheduled_at  timestamptz NOT NULL,               -- 먹어야 했던 시각
  status        varchar(10) NOT NULL CHECK (status IN ('TAKEN', 'SKIPPED', 'MISSED')),
  taken_at      timestamptz,                        -- 실제 먹은 시각
  CHECK ((status = 'TAKEN') = (taken_at IS NOT NULL)), -- TAKEN ⇔ taken_at 있음 (TS 판별 유니온과 같은 규칙)
  UNIQUE (schedule_id, scheduled_at)                -- 같은 회차 기록은 하나
);

-- 달력·통계 화면이 "사용자 + 기간"으로 조회하니까 그 순서로 인덱스
CREATE INDEX idx_intake_user_time ON intake_record (user_id, scheduled_at);
CREATE INDEX idx_med_user ON medication (user_id);
