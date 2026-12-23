-- 처방 묶음 추가 (2026-12-23). 어제(12/22) 확정본으로 만든 DB에 데이터를 지우지 않고 적용해요.
-- 실행: docker exec -i pill-postgres psql -U pill -d pillcare < design/migrations/2026-12-23-prescription.sql
-- 한 트랜잭션이라 중간에 에러가 나면 아무것도 안 바뀌어요. 두 번 실행하면 "이미 있음" 에러가 나요(이미 적용된 것).
BEGIN;

-- 1) 처방 묶음 테이블 (감기·위염처럼 한 번에 받은 약들)
CREATE TABLE prescription (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,  -- 묶음 ID
  user_id       bigint NOT NULL REFERENCES app_user(id) ON DELETE CASCADE,  -- 누구의 처방인지
  name          varchar(100) NOT NULL,               -- 증상 '감기', '위염' (화면에는 "증상"으로 보여요)
  hospital      varchar(100),                        -- 병원·약국 이름 (선택)
  prescribed_on date,                                -- 처방일 (선택)
  created_at    timestamptz NOT NULL DEFAULT now(),   -- 입력 시각
  created_by    bigint,                              -- 입력한 사용자 ID
  updated_at    timestamptz NOT NULL DEFAULT now(),   -- 수정 시각
  updated_by    bigint,                              -- 수정한 사용자 ID
  deleted_at    timestamptz,                         -- 삭제 시각 (NULL이면 살아 있음)
  deleted_by    bigint                               -- 삭제한 사용자 ID
);

-- 2) 약에 묶음 칸 추가. NULL 허용이라 기존 약은 그대로 "묶음 없음"
--    (ADD COLUMN은 맨 뒤에 붙어서 새로 만든 DB와 컬럼 순서만 달라요. 동작은 같아요)
ALTER TABLE medication
  ADD COLUMN prescription_id bigint REFERENCES prescription(id) ON DELETE CASCADE;

-- 3) 인덱스: 묶음 아래 약들을 꺼낼 때 (묶음째 먹음·기간 연장)
CREATE INDEX idx_med_prescription ON medication (prescription_id) WHERE deleted_at IS NULL;

-- 4) 한글 설명
COMMENT ON TABLE  prescription               IS '처방 묶음 (감기·위염처럼 한 번에 받은 약들)';
COMMENT ON COLUMN prescription.id            IS '묶음 ID';
COMMENT ON COLUMN prescription.user_id       IS '사용자 ID';
COMMENT ON COLUMN prescription.name          IS '증상 (감기, 위염)';
COMMENT ON COLUMN prescription.hospital      IS '병원·약국 이름';
COMMENT ON COLUMN prescription.prescribed_on IS '처방일';
COMMENT ON COLUMN prescription.created_at    IS '입력 시각';
COMMENT ON COLUMN prescription.created_by    IS '입력한 사용자 ID';
COMMENT ON COLUMN prescription.updated_at    IS '수정 시각';
COMMENT ON COLUMN prescription.updated_by    IS '수정한 사용자 ID';
COMMENT ON COLUMN prescription.deleted_at    IS '삭제 시각 (NULL이면 살아 있음)';
COMMENT ON COLUMN prescription.deleted_by    IS '삭제한 사용자 ID';
COMMENT ON COLUMN medication.prescription_id IS '처방 묶음 ID (묶음 없으면 NULL)';

COMMIT;

-- 확인: prescription_id 칸이 생겼는지 (\d medication 으로도 볼 수 있어요)
SELECT column_name, data_type FROM information_schema.columns
WHERE table_name = 'medication' AND column_name = 'prescription_id';
