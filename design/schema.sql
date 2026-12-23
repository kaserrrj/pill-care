-- 약 복용 앱 테이블 설계 (화면 기준, 2026-12-22 확정, 12-23 처방 묶음 추가)
-- 실행: docker exec -i pill-postgres psql -U pill -d pillcare < design/schema.sql
-- 공통 6컬럼과 change_history는 백엔드 공통 코드가 채워요 (6단계: JPA Auditing + 엔티티 리스너)
-- 삭제 규칙: DELETE 안 씀. 모든 테이블은 deleted_at·deleted_by를 채우는 플래그 삭제
--   약 목록(S03)·오늘(S02)은 삭제한 약을 뺌
--   달력(S05)·날짜 상세(S06)·통계(S07)는 삭제한 약의 지난 기록과 약 이름도 보여 줌 (약·일정의 deleted_at은 안 따짐)
--   단, 되돌리기로 삭제한 복용 기록(intake_record.deleted_at 있음)은 어디서나 뺌
-- 그래서 유니크 제약은 '살아 있는 줄끼리만' 검사하는 부분 유니크 인덱스(WHERE deleted_at IS NULL)로 둠
-- 동작 규칙(테이블 밖, 백엔드·앱에서): 체크한 기록이 있는 날 일정을 고치면 새 일정은 내일부터 / 로컬 모드는 앱을 열 때 밀린 놓침을 채움
-- 맨 위 DROP은 다시 실행하기 쉽게 넣은 실습용이에요 (데이터가 지워져요)
DROP TABLE IF EXISTS change_history, intake_record, schedule_time, medication_schedule,
  medication, prescription, share_permission, user_setting, app_user CASCADE;

-- 사용자: 로그인 정보만 (S01, S01-2)
CREATE TABLE app_user (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,  -- 사용자 ID (자동 증가)
  email         varchar(255) NOT NULL,                -- 이메일 (로그인 아이디, 아래 인덱스로 대소문자 무시 중복 금지)
  password_hash varchar(100) NOT NULL,            -- 비밀번호 원문은 저장하지 않음
  nickname      varchar(50)  NOT NULL,                -- 화면에 보일 이름
  created_at    timestamptz NOT NULL DEFAULT now(),   -- 입력 시각
  created_by    bigint,                              -- 입력한 사용자 ID (본인 가입이면 NULL)
  updated_at    timestamptz NOT NULL DEFAULT now(),   -- 수정 시각 (백엔드 공통 코드가 넣음)
  updated_by    bigint,                              -- 수정한 사용자 ID
  deleted_at    timestamptz,                         -- 삭제 시각 (NULL이면 살아 있음, 삭제는 이 값만 채움)
  deleted_by    bigint                               -- 삭제한 사용자 ID
);

-- Mom@a.com 과 mom@a.com 을 같은 이메일로 보고 중복 가입 막기
CREATE UNIQUE INDEX uq_app_user_email ON app_user (lower(email)) WHERE deleted_at IS NULL;  -- 탈퇴한 줄은 빼고 검사

-- 사용자 설정 (S11): 사용자 1명당 1줄
CREATE TABLE user_setting (
  user_id            bigint PRIMARY KEY REFERENCES app_user(id) ON DELETE CASCADE,  -- 사용자 ID (1:1이라 이게 PK)
  remind_enabled     boolean  NOT NULL DEFAULT true,   -- 복용 알림 켜기
  remind_after_min   smallint NOT NULL DEFAULT 15 CHECK (remind_after_min BETWEEN 5 AND 120),  -- 재알림 간격(분)
  breakfast_time     time     NOT NULL DEFAULT '08:00',  -- 기본 아침 시각
  lunch_time         time     NOT NULL DEFAULT '12:30',  -- 기본 점심 시각
  dinner_time        time     NOT NULL DEFAULT '18:30',  -- 기본 저녁 시각
  refill_notice_days smallint NOT NULL DEFAULT 7 CHECK (refill_notice_days BETWEEN 0 AND 30),  -- 재처방 알림: 끝나기 며칠 전
  created_at    timestamptz NOT NULL DEFAULT now(),   -- 입력 시각
  created_by    bigint,                              -- 입력한 사용자 ID (배치·시스템이면 NULL)
  updated_at    timestamptz NOT NULL DEFAULT now(),   -- 수정 시각 (백엔드 공통 코드가 넣음)
  updated_by    bigint,                              -- 수정한 사용자 ID
  deleted_at    timestamptz,                         -- 삭제 시각 (NULL이면 살아 있음, 삭제는 이 값만 채움)
  deleted_by    bigint                               -- 삭제한 사용자 ID
);

-- 가족 공유 (S08, 나중): 테이블만 미리
CREATE TABLE share_permission (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_user_id  bigint NOT NULL REFERENCES app_user(id) ON DELETE CASCADE,  -- 기록 주인
  viewer_user_id bigint NOT NULL REFERENCES app_user(id) ON DELETE CASCADE,  -- 볼 수 있는 사람
  role           varchar(10) NOT NULL DEFAULT 'VIEW' CHECK (role IN ('VIEW', 'EDIT')),  -- 보기 / 고치기
  created_at    timestamptz NOT NULL DEFAULT now(),   -- 입력 시각
  created_by    bigint,                              -- 입력한 사용자 ID (배치·시스템이면 NULL)
  updated_at    timestamptz NOT NULL DEFAULT now(),   -- 수정 시각 (백엔드 공통 코드가 넣음)
  updated_by    bigint,                              -- 수정한 사용자 ID
  deleted_at    timestamptz,                         -- 삭제 시각 (NULL이면 살아 있음, 삭제는 이 값만 채움)
  deleted_by    bigint,                              -- 삭제한 사용자 ID
  CHECK (owner_user_id <> viewer_user_id)  -- 나에게 나를 공유 안 됨
);
-- 같은 사람에게 두 번 공유 안 됨 (삭제된 줄은 빼고 검사)
CREATE UNIQUE INDEX uq_share ON share_permission (owner_user_id, viewer_user_id) WHERE deleted_at IS NULL;

-- 처방 묶음 (S03 묶음 목록, S10 약봉투 등록, 2026-12-23 추가): 감기·위염처럼 한 번에 받은 약들을 묶음
-- 묶음 없이 약만 등록해도 돼요 (medication.prescription_id가 NULL)
CREATE TABLE prescription (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,  -- 묶음 ID
  user_id       bigint NOT NULL REFERENCES app_user(id) ON DELETE CASCADE,  -- 누구의 처방인지
  name          varchar(100) NOT NULL,               -- 증상 '감기', '위염' (화면에는 "증상"으로 보여요)
  hospital      varchar(100),                        -- 병원·약국 이름 (선택)
  prescribed_on date,                                -- 처방일 (선택)
  created_at    timestamptz NOT NULL DEFAULT now(),   -- 입력 시각
  created_by    bigint,                              -- 입력한 사용자 ID (배치·시스템이면 NULL)
  updated_at    timestamptz NOT NULL DEFAULT now(),   -- 수정 시각 (백엔드 공통 코드가 넣음)
  updated_by    bigint,                              -- 수정한 사용자 ID
  deleted_at    timestamptz,                         -- 삭제 시각 (NULL이면 살아 있음, 삭제는 이 값만 채움)
  deleted_by    bigint                               -- 삭제한 사용자 ID
);

-- 약 (S03, S04, S10)
CREATE TABLE medication (
  id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,  -- 약 ID
  user_id    bigint NOT NULL REFERENCES app_user(id) ON DELETE CASCADE,  -- 누구의 약인지
  prescription_id bigint REFERENCES prescription(id) ON DELETE CASCADE,  -- 처방 묶음 (묶음 없으면 NULL)
  name       varchar(200) NOT NULL,     -- 약 이름
  item_seq   varchar(20),                -- 식약처 품목기준코드: 검색으로 골랐을 때만. DUR 확인에 씀
  strength   varchar(30),                -- 함량 '5mg', '25mcg' (단위가 여러 가지라 글자로)
  memo       text,                      -- 메모 (선택)
  created_at    timestamptz NOT NULL DEFAULT now(),   -- 입력 시각
  created_by    bigint,                              -- 입력한 사용자 ID (배치·시스템이면 NULL)
  updated_at    timestamptz NOT NULL DEFAULT now(),   -- 수정 시각 (백엔드 공통 코드가 넣음)
  updated_by    bigint,                              -- 수정한 사용자 ID
  deleted_at    timestamptz,                         -- 삭제 시각 (NULL이면 살아 있음, 삭제는 이 값만 채움)
  deleted_by    bigint                               -- 삭제한 사용자 ID
);

-- 복용 일정 (S04): 일정을 고치면 기존 줄은 어제로 끝내고 새 줄을 오늘부터 시작
CREATE TABLE medication_schedule (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  medication_id bigint NOT NULL REFERENCES medication(id) ON DELETE CASCADE,  -- 어떤 약의 일정인지
  kind          varchar(10) NOT NULL CHECK (kind IN ('DAILY', 'WEEKLY', 'INTERVAL')),  -- 매일 / 요일마다 / N시간마다
  meal_timing   varchar(15) NOT NULL DEFAULT 'ANYTIME'
                CHECK (meal_timing IN ('BEFORE_MEAL', 'AFTER_MEAL', 'ANYTIME')),  -- 식전 / 식후 / 상관없음
  every_hours   smallint CHECK (every_hours BETWEEN 1 AND 24),  -- N시간마다일 때만
  dose_qty      numeric(4,1) NOT NULL DEFAULT 1 CHECK (dose_qty > 0),  -- 한 번에 몇 정
  start_date    date NOT NULL,           -- 복용 시작일
  end_date      date,                    -- 처방 기간으로 자동 계산, 기간 연장 = 이 값 늘리기, 비우면 계속
  created_at    timestamptz NOT NULL DEFAULT now(),   -- 입력 시각
  created_by    bigint,                              -- 입력한 사용자 ID (배치·시스템이면 NULL)
  updated_at    timestamptz NOT NULL DEFAULT now(),   -- 수정 시각 (백엔드 공통 코드가 넣음)
  updated_by    bigint,                              -- 수정한 사용자 ID
  deleted_at    timestamptz,                         -- 삭제 시각 (NULL이면 살아 있음, 삭제는 이 값만 채움)
  deleted_by    bigint,                              -- 삭제한 사용자 ID
  CHECK ((kind = 'INTERVAL') = (every_hours IS NOT NULL)),  -- N시간마다면 간격 필수, 아니면 비움
  CHECK (end_date IS NULL OR end_date >= start_date - 1)  -- 오늘 등록 후 바로 끝내기(어제로) 허용
);

-- 먹을 시각 (S04 시각 칸, S10 기본 식사 시각으로 채움)
CREATE TABLE schedule_time (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  schedule_id bigint NOT NULL REFERENCES medication_schedule(id) ON DELETE CASCADE,  -- 어떤 일정의 시각인지
  weekday     smallint CHECK (weekday BETWEEN 0 AND 6),  -- 매일이면 NULL, 0=일~6=토
  time_of_day time NOT NULL,                             -- 먹을 시각
  created_at    timestamptz NOT NULL DEFAULT now(),   -- 입력 시각
  created_by    bigint,                              -- 입력한 사용자 ID (배치·시스템이면 NULL)
  updated_at    timestamptz NOT NULL DEFAULT now(),   -- 수정 시각 (백엔드 공통 코드가 넣음)
  updated_by    bigint,                              -- 수정한 사용자 ID
  deleted_at    timestamptz,                         -- 삭제 시각 (NULL이면 살아 있음, 삭제는 이 값만 채움)
  deleted_by    bigint                               -- 삭제한 사용자 ID
);
-- 같은 시각 중복 안 됨 (weekday NULL끼리도 같은 값으로, 삭제된 줄은 빼고)
CREATE UNIQUE INDEX uq_schedule_time ON schedule_time (schedule_id, weekday, time_of_day) NULLS NOT DISTINCT WHERE deleted_at IS NULL;

-- 복용 기록 (S02 체크, S06 보기, S06-2 고치기)
-- 놓침(MISSED)은 자정이 지난 뒤 백엔드 배치가 체크 없는 회차에 넣어요
CREATE TABLE intake_record (
  id           bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id      bigint NOT NULL REFERENCES app_user(id) ON DELETE CASCADE,  -- 조회·권한 확인용 (일정→약→사용자로도 알 수 있지만 빠르게)
  schedule_id  bigint NOT NULL REFERENCES medication_schedule(id) ON DELETE CASCADE,  -- 어떤 일정의 회차인지
  scheduled_at timestamptz NOT NULL,     -- 먹어야 했던 시각
  status       varchar(10) NOT NULL CHECK (status IN ('TAKEN', 'SKIPPED', 'MISSED')),  -- 먹음 / 건너뜀 / 놓침
  taken_at     timestamptz,             -- 실제 먹은 시각
  created_at    timestamptz NOT NULL DEFAULT now(),   -- 입력 시각
  created_by    bigint,                              -- 입력한 사용자 ID (배치·시스템이면 NULL)
  updated_at    timestamptz NOT NULL DEFAULT now(),   -- 수정 시각 (백엔드 공통 코드가 넣음)
  updated_by    bigint,                              -- 수정한 사용자 ID
  deleted_at    timestamptz,                         -- 삭제 시각 (NULL이면 살아 있음, 삭제는 이 값만 채움)
  deleted_by    bigint,                              -- 삭제한 사용자 ID
  CHECK ((status = 'TAKEN') = (taken_at IS NOT NULL))  -- 먹음이면 먹은 시각 필수, 아니면 비움
);
-- 같은 회차 기록은 하나만 (되돌리기로 삭제한 줄은 빼고 검사 → 다시 체크 가능)
CREATE UNIQUE INDEX uq_intake_dose ON intake_record (schedule_id, scheduled_at) WHERE deleted_at IS NULL;
-- 인덱스: 달력·통계가 '사용자 + 기간'으로 조회해서
CREATE INDEX idx_intake_user_time ON intake_record (user_id, scheduled_at);
-- 인덱스: 약 목록을 사용자별로 조회해서
CREATE INDEX idx_med_user ON medication (user_id) WHERE deleted_at IS NULL;
-- 인덱스: 묶음 아래 약들을 꺼낼 때 (묶음째 먹음·기간 연장)
CREATE INDEX idx_med_prescription ON medication (prescription_id) WHERE deleted_at IS NULL;

-- ─────────────────────────────────────────────
-- 변경 이력: 위 8개 테이블의 입력·수정·삭제를 백엔드 공통 코드가 한 줄씩 남겨요 (트리거 안 씀)
-- (예: S06-2에서 지난 기록을 고치면 고치기 전·후 값이 여기 남음)
-- ─────────────────────────────────────────────
CREATE TABLE change_history (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,  -- 이력 ID
  user_id     bigint      NOT NULL,                  -- 데이터 주인 사용자 ID (탈퇴 시 이력도 지우려고, FK는 안 검)
  table_name  varchar(40) NOT NULL,                  -- 바뀐 테이블
  row_id      bigint      NOT NULL,                  -- 바뀐 줄의 ID (user_setting은 user_id)
  action      varchar(6)  NOT NULL CHECK (action IN ('INSERT', 'UPDATE', 'DELETE')),  -- 입력 / 수정 / 삭제(플래그)
  before_data jsonb,                                 -- 바뀌기 전 값 (수정·삭제는 바뀐 컬럼만, 입력이면 NULL, 비밀번호는 빼고)
  after_data  jsonb,                                 -- 바뀐 뒤 값
  changed_at  timestamptz NOT NULL DEFAULT now(),    -- 바뀐 시각
  changed_by  bigint                                 -- 바꾼 사용자 ID (배치·시스템이면 NULL)
);
-- 인덱스: "이 줄이 어떻게 바뀌어 왔나"를 시간순으로 볼 때
CREATE INDEX idx_history_row ON change_history (table_name, row_id, changed_at);
-- 인덱스: 회원 탈퇴 때 그 사람 이력을 한 번에 지울 때
CREATE INDEX idx_history_user ON change_history (user_id);

-- ─────────────────────────────────────────────
-- 테이블·컬럼 한글 설명 (DBeaver 등 DB 도구에서 보여요)
-- ─────────────────────────────────────────────
COMMENT ON TABLE  app_user                    IS '사용자 (로그인 정보)';
COMMENT ON COLUMN app_user.id                 IS '사용자 ID';
COMMENT ON COLUMN app_user.email              IS '이메일 (로그인 아이디, 중복 불가)';
COMMENT ON COLUMN app_user.password_hash      IS '암호화한 비밀번호 (원문 저장 안 함)';
COMMENT ON COLUMN app_user.nickname           IS '화면에 보일 이름';

COMMENT ON TABLE  user_setting                    IS '사용자 설정 (S11, 사용자당 1줄)';
COMMENT ON COLUMN user_setting.user_id            IS '사용자 ID';
COMMENT ON COLUMN user_setting.remind_enabled     IS '복용 알림 켜기 여부';
COMMENT ON COLUMN user_setting.remind_after_min   IS '재알림 간격 (분)';
COMMENT ON COLUMN user_setting.breakfast_time     IS '기본 아침 식사 시각';
COMMENT ON COLUMN user_setting.lunch_time         IS '기본 점심 식사 시각';
COMMENT ON COLUMN user_setting.dinner_time        IS '기본 저녁 식사 시각';
COMMENT ON COLUMN user_setting.refill_notice_days IS '처방 기간 끝나기 며칠 전에 재처방 알림';

COMMENT ON TABLE  share_permission                IS '가족 공유 권한 (S08, 나중 단계)';
COMMENT ON COLUMN share_permission.id             IS '공유 ID';
COMMENT ON COLUMN share_permission.owner_user_id  IS '기록 주인 사용자 ID';
COMMENT ON COLUMN share_permission.viewer_user_id IS '기록을 볼 수 있는 사용자 ID';
COMMENT ON COLUMN share_permission.role           IS '권한 (VIEW 보기 / EDIT 고치기)';

COMMENT ON TABLE  prescription               IS '처방 묶음 (감기·위염처럼 한 번에 받은 약들)';
COMMENT ON COLUMN prescription.id            IS '묶음 ID';
COMMENT ON COLUMN prescription.user_id       IS '사용자 ID';
COMMENT ON COLUMN prescription.name          IS '증상 (감기, 위염)';
COMMENT ON COLUMN prescription.hospital      IS '병원·약국 이름';
COMMENT ON COLUMN prescription.prescribed_on IS '처방일';

COMMENT ON TABLE  medication            IS '약';
COMMENT ON COLUMN medication.id         IS '약 ID';
COMMENT ON COLUMN medication.user_id    IS '사용자 ID';
COMMENT ON COLUMN medication.name       IS '약 이름';
COMMENT ON COLUMN medication.item_seq   IS '식약처 품목기준코드 (검색·사진으로 골랐을 때, DUR 확인용)';
COMMENT ON COLUMN medication.strength   IS '함량 (예: 5mg, 25mcg)';
COMMENT ON COLUMN medication.memo       IS '메모';
COMMENT ON COLUMN medication.prescription_id IS '처방 묶음 ID (묶음 없으면 NULL)';

COMMENT ON TABLE  medication_schedule               IS '복용 일정 (고치면 기존 줄은 어제로 끝내고 새 줄 추가)';
COMMENT ON COLUMN medication_schedule.id            IS '일정 ID';
COMMENT ON COLUMN medication_schedule.medication_id IS '약 ID';
COMMENT ON COLUMN medication_schedule.kind          IS '종류 (DAILY 매일 / WEEKLY 요일마다 / INTERVAL N시간마다)';
COMMENT ON COLUMN medication_schedule.meal_timing   IS '식사 (BEFORE_MEAL 식전 / AFTER_MEAL 식후 / ANYTIME 상관없음)';
COMMENT ON COLUMN medication_schedule.every_hours   IS 'N시간마다일 때 간격 (시간)';
COMMENT ON COLUMN medication_schedule.dose_qty      IS '한 번에 먹는 개수 (정)';
COMMENT ON COLUMN medication_schedule.start_date    IS '복용 시작일';
COMMENT ON COLUMN medication_schedule.end_date      IS '복용 종료일 (처방 기간으로 계산, 비우면 계속)';

COMMENT ON TABLE  schedule_time             IS '먹을 시각 (일정 하나에 여러 줄)';
COMMENT ON COLUMN schedule_time.id          IS '시각 ID';
COMMENT ON COLUMN schedule_time.schedule_id IS '일정 ID';
COMMENT ON COLUMN schedule_time.weekday     IS '요일 (0=일 ~ 6=토, 매일이면 NULL)';
COMMENT ON COLUMN schedule_time.time_of_day IS '먹을 시각';

COMMENT ON TABLE  intake_record              IS '복용 기록 (먹을 시각 한 번에 1줄)';
COMMENT ON COLUMN intake_record.id           IS '기록 ID';
COMMENT ON COLUMN intake_record.user_id      IS '사용자 ID (조회·권한 확인용으로 중복 저장)';
COMMENT ON COLUMN intake_record.schedule_id  IS '일정 ID';
COMMENT ON COLUMN intake_record.scheduled_at IS '먹어야 했던 시각';
COMMENT ON COLUMN intake_record.status       IS '상태 (TAKEN 먹음 / SKIPPED 건너뜀 / MISSED 놓침)';
COMMENT ON COLUMN intake_record.taken_at     IS '실제 먹은 시각 (먹음일 때만)';

-- 공통 컬럼 6개 (8개 테이블 모두)
COMMENT ON COLUMN app_user.created_at IS '입력 시각';
COMMENT ON COLUMN app_user.created_by IS '입력한 사용자 ID';
COMMENT ON COLUMN app_user.updated_at IS '수정 시각';
COMMENT ON COLUMN app_user.updated_by IS '수정한 사용자 ID';
COMMENT ON COLUMN app_user.deleted_at IS '삭제 시각 (NULL이면 살아 있음)';
COMMENT ON COLUMN app_user.deleted_by IS '삭제한 사용자 ID';
COMMENT ON COLUMN user_setting.created_at IS '입력 시각';
COMMENT ON COLUMN user_setting.created_by IS '입력한 사용자 ID';
COMMENT ON COLUMN user_setting.updated_at IS '수정 시각';
COMMENT ON COLUMN user_setting.updated_by IS '수정한 사용자 ID';
COMMENT ON COLUMN user_setting.deleted_at IS '삭제 시각 (NULL이면 살아 있음)';
COMMENT ON COLUMN user_setting.deleted_by IS '삭제한 사용자 ID';
COMMENT ON COLUMN share_permission.created_at IS '입력 시각';
COMMENT ON COLUMN share_permission.created_by IS '입력한 사용자 ID';
COMMENT ON COLUMN share_permission.updated_at IS '수정 시각';
COMMENT ON COLUMN share_permission.updated_by IS '수정한 사용자 ID';
COMMENT ON COLUMN share_permission.deleted_at IS '삭제 시각 (NULL이면 살아 있음)';
COMMENT ON COLUMN share_permission.deleted_by IS '삭제한 사용자 ID';
COMMENT ON COLUMN prescription.created_at IS '입력 시각';
COMMENT ON COLUMN prescription.created_by IS '입력한 사용자 ID';
COMMENT ON COLUMN prescription.updated_at IS '수정 시각';
COMMENT ON COLUMN prescription.updated_by IS '수정한 사용자 ID';
COMMENT ON COLUMN prescription.deleted_at IS '삭제 시각 (NULL이면 살아 있음)';
COMMENT ON COLUMN prescription.deleted_by IS '삭제한 사용자 ID';
COMMENT ON COLUMN medication.created_at IS '입력 시각';
COMMENT ON COLUMN medication.created_by IS '입력한 사용자 ID';
COMMENT ON COLUMN medication.updated_at IS '수정 시각';
COMMENT ON COLUMN medication.updated_by IS '수정한 사용자 ID';
COMMENT ON COLUMN medication.deleted_at IS '삭제 시각 (NULL이면 살아 있음)';
COMMENT ON COLUMN medication.deleted_by IS '삭제한 사용자 ID';
COMMENT ON COLUMN medication_schedule.created_at IS '입력 시각';
COMMENT ON COLUMN medication_schedule.created_by IS '입력한 사용자 ID';
COMMENT ON COLUMN medication_schedule.updated_at IS '수정 시각';
COMMENT ON COLUMN medication_schedule.updated_by IS '수정한 사용자 ID';
COMMENT ON COLUMN medication_schedule.deleted_at IS '삭제 시각 (NULL이면 살아 있음)';
COMMENT ON COLUMN medication_schedule.deleted_by IS '삭제한 사용자 ID';
COMMENT ON COLUMN schedule_time.created_at IS '입력 시각';
COMMENT ON COLUMN schedule_time.created_by IS '입력한 사용자 ID';
COMMENT ON COLUMN schedule_time.updated_at IS '수정 시각';
COMMENT ON COLUMN schedule_time.updated_by IS '수정한 사용자 ID';
COMMENT ON COLUMN schedule_time.deleted_at IS '삭제 시각 (NULL이면 살아 있음)';
COMMENT ON COLUMN schedule_time.deleted_by IS '삭제한 사용자 ID';
COMMENT ON COLUMN intake_record.created_at IS '입력 시각';
COMMENT ON COLUMN intake_record.created_by IS '입력한 사용자 ID';
COMMENT ON COLUMN intake_record.updated_at IS '수정 시각';
COMMENT ON COLUMN intake_record.updated_by IS '수정한 사용자 ID';
COMMENT ON COLUMN intake_record.deleted_at IS '삭제 시각 (NULL이면 살아 있음)';
COMMENT ON COLUMN intake_record.deleted_by IS '삭제한 사용자 ID';

COMMENT ON TABLE  change_history             IS '변경 이력 (백엔드 공통 코드가 기록)';
COMMENT ON COLUMN change_history.id          IS '이력 ID';
COMMENT ON COLUMN change_history.user_id     IS '데이터 주인 사용자 ID (탈퇴 시 삭제용)';
COMMENT ON COLUMN change_history.table_name  IS '바뀐 테이블';
COMMENT ON COLUMN change_history.row_id      IS '바뀐 줄의 ID';
COMMENT ON COLUMN change_history.action      IS '입력 / 수정 / 삭제';
COMMENT ON COLUMN change_history.before_data IS '바뀌기 전 값 (JSON)';
COMMENT ON COLUMN change_history.after_data  IS '바뀐 뒤 값 (JSON)';
COMMENT ON COLUMN change_history.changed_at  IS '바뀐 시각';
COMMENT ON COLUMN change_history.changed_by  IS '바꾼 사용자 ID';
