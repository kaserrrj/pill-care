-- 예시 데이터 (화면 샘플과 같은 값). 실행: docker exec -i pill-postgres psql -U pill -d pillcare < design/seed.sql
-- DB 트리거가 없어서 백엔드가 할 일(공통 컬럼, 이력)을 여기서는 직접 적어요
INSERT INTO app_user (email, password_hash, nickname) VALUES ('mom@example.com', '$2a$10$examplehash', '엄마');
INSERT INTO user_setting (user_id, created_by) VALUES (1, 1);
-- 가족 공유 예 (S08은 나중이지만 테이블은 미리): 딸(2)이 엄마(1)의 기록을 봄
INSERT INTO app_user (email, password_hash, nickname) VALUES ('daughter@example.com', '$2a$10$examplehash', '딸');
INSERT INTO user_setting (user_id, created_by) VALUES (2, 2);
INSERT INTO share_permission (owner_user_id, viewer_user_id, role, created_by) VALUES (1, 2, 'VIEW', 1);
-- 처방 묶음 (12/23 추가): 위장약은 '위염' 묶음, 혈압약·비타민D는 묶음 없이
INSERT INTO prescription (user_id, name, hospital, prescribed_on, created_by) VALUES (1, '위염', '○○내과', '2026-12-29', 1);
INSERT INTO medication (user_id, prescription_id, name, strength, created_by) VALUES
  (1, NULL, '혈압약', '5mg', 1), (1, 1, '위장약', NULL, 1), (1, NULL, '비타민D', '25mcg', 1);
INSERT INTO medication_schedule (medication_id, kind, meal_timing, start_date, end_date, created_by) VALUES
  (1, 'DAILY',  'AFTER_MEAL',  '2026-12-28', '2027-03-27', 1),  -- 3개월
  (2, 'DAILY',  'BEFORE_MEAL', '2026-12-29', '2027-01-04', 1),  -- 7일분
  (3, 'WEEKLY', 'ANYTIME',     '2026-12-28', NULL, 1);
INSERT INTO schedule_time (schedule_id, weekday, time_of_day, created_by) VALUES
  (1, NULL, '08:00', 1), (1, NULL, '20:00', 1),
  (2, NULL, '07:30', 1), (2, NULL, '12:30', 1), (2, NULL, '18:30', 1),
  (3, 1, '09:00', 1), (3, 4, '09:00', 1);
-- 12/30 (S06): 5번 중 3번 먹음, 1번 건너뜀, 1번 놓침
INSERT INTO intake_record (user_id, schedule_id, scheduled_at, status, taken_at, created_by) VALUES
  (1, 2, '2026-12-30 07:30+09', 'TAKEN',   '2026-12-30 07:41+09', 1),
  (1, 1, '2026-12-30 08:00+09', 'TAKEN',   '2026-12-30 08:12+09', 1),
  (1, 2, '2026-12-30 12:30+09', 'SKIPPED', NULL,                  1),
  (1, 2, '2026-12-30 18:30+09', 'TAKEN',   '2026-12-30 18:40+09', 1);
-- 놓침은 자정 배치가 넣어서 입력자가 NULL
INSERT INTO intake_record (user_id, schedule_id, scheduled_at, status, taken_at) VALUES
  (1, 1, '2026-12-30 20:00+09', 'MISSED',  NULL);
-- S06-2 기록 고치기 예: 07:30 먹은 시각을 07:41 → 07:35로 (이력에 전·후 값이 남음)
UPDATE intake_record SET taken_at = '2026-12-30 07:35+09', updated_at = now(), updated_by = 1 WHERE id = 1;
INSERT INTO change_history (user_id, table_name, row_id, action, before_data, after_data, changed_by) VALUES
  (1, 'intake_record', 1, 'UPDATE', '{"taken_at": "2026-12-30T07:41:00+09:00"}', '{"taken_at": "2026-12-30T07:35:00+09:00"}', 1);
-- 일정 변경 예: 혈압약 저녁 시각을 12/31부터 21:00으로 → 기존 일정은 12/30로 끝내고 새 일정
UPDATE medication_schedule SET end_date = '2026-12-30', updated_at = now(), updated_by = 1 WHERE id = 1;
INSERT INTO change_history (user_id, table_name, row_id, action, before_data, after_data, changed_by) VALUES
  (1, 'medication_schedule', 1, 'UPDATE', '{"end_date": "2027-03-27"}', '{"end_date": "2026-12-30"}', 1);
INSERT INTO medication_schedule (medication_id, kind, meal_timing, start_date, end_date, created_by) VALUES (1, 'DAILY', 'AFTER_MEAL', '2026-12-31', '2027-03-27', 1);
INSERT INTO schedule_time (schedule_id, weekday, time_of_day, created_by) VALUES (4, NULL, '08:00', 1), (4, NULL, '21:00', 1);
-- 삭제 예: 잘못 등록한 약 지우기 = 플래그만 채움 (DELETE 안 씀)
INSERT INTO medication (user_id, name, created_by) VALUES (1, '혈압약 (잘못 등록)', 1);
UPDATE medication SET deleted_at = now(), deleted_by = 1 WHERE id = 4;
INSERT INTO change_history (user_id, table_name, row_id, action, before_data, after_data, changed_by) VALUES
  (1, 'medication', 4, 'DELETE', '{"deleted_at": null}', jsonb_build_object('deleted_at', now()), 1);
-- 되돌리기 예: 12/30 18:30 먹음을 되돌렸다가 다시 체크 (삭제된 줄이 있어도 새로 넣을 수 있음)
UPDATE intake_record SET deleted_at = now(), deleted_by = 1 WHERE schedule_id = 2 AND scheduled_at = '2026-12-30 18:30+09';
INSERT INTO intake_record (user_id, schedule_id, scheduled_at, status, taken_at, created_by) VALUES
  (1, 2, '2026-12-30 18:30+09', 'TAKEN', '2026-12-30 18:45+09', 1);
-- 12/31 (S02 오늘 화면): 07:30 위장약 건너뜀, 08:00 혈압약 먹음 (새 일정 4), 나머지는 아직
INSERT INTO intake_record (user_id, schedule_id, scheduled_at, status, taken_at, created_by) VALUES
  (1, 2, '2026-12-31 07:30+09', 'SKIPPED', NULL,                  1),
  (1, 4, '2026-12-31 08:00+09', 'TAKEN',   '2026-12-31 08:05+09', 1);

-- 처방 묶음 예 (S03 복용 끝남): 12/20 감기로 3일분, 약 2개가 같은 시각에 → 오늘 화면에서 "08:00 감기 (2개)"로 묶임
INSERT INTO prescription (user_id, name, hospital, prescribed_on, created_by) VALUES (1, '감기', '△△이비인후과', '2026-12-20', 1);  -- 묶음 2
INSERT INTO medication (user_id, prescription_id, name, created_by) VALUES (1, 2, '콧물약', 1), (1, 2, '기침약', 1);       -- 약 5, 6
INSERT INTO medication_schedule (medication_id, kind, meal_timing, start_date, end_date, created_by) VALUES
  (5, 'DAILY', 'AFTER_MEAL', '2026-12-20', '2026-12-22', 1),   -- 일정 5
  (6, 'DAILY', 'AFTER_MEAL', '2026-12-20', '2026-12-22', 1);   -- 일정 6
INSERT INTO schedule_time (schedule_id, weekday, time_of_day, created_by) VALUES
  (5, NULL, '08:00', 1), (5, NULL, '13:00', 1), (5, NULL, '19:00', 1),
  (6, NULL, '08:00', 1), (6, NULL, '13:00', 1), (6, NULL, '19:00', 1);
-- 12/21 08:00 감기 묶음을 한 번에 "먹음" (POST /api/intakes/batch → 약마다 한 줄씩)
INSERT INTO intake_record (user_id, schedule_id, scheduled_at, status, taken_at, created_by) VALUES
  (1, 5, '2026-12-21 08:00+09', 'TAKEN', '2026-12-21 08:10+09', 1),
  (1, 6, '2026-12-21 08:00+09', 'TAKEN', '2026-12-21 08:10+09', 1);
