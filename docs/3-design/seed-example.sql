-- 예시 데이터: 엄마(1)가 자녀(2)에게 기록 열람 권한을 줌
INSERT INTO app_user (email, nickname) VALUES ('mom@example.com', '엄마'), ('me@example.com', '나');
INSERT INTO share_permission (owner_user_id, viewer_user_id) VALUES (1, 2);

INSERT INTO medication (user_id, name, dose_mg, memo) VALUES
  (1, '혈압약', 5, '아침 식후'),
  (1, '비타민D', 25, NULL);

INSERT INTO medication_schedule (medication_id, kind, meal_timing, start_date) VALUES
  (1, 'DAILY',  'AFTER_MEAL', '2026-12-28'),
  (2, 'WEEKLY', 'ANYTIME',    '2026-12-28');
INSERT INTO schedule_time (schedule_id, weekday, time_of_day) VALUES
  (1, NULL, '08:00'), (1, NULL, '20:00'),   -- 매일 8시, 20시
  (2, 1, '09:00'), (2, 4, '09:00');         -- 월·목 9시

INSERT INTO intake_record (user_id, schedule_id, scheduled_at, status, taken_at) VALUES
  (1, 1, '2026-12-30 08:00+09', 'TAKEN',  '2026-12-30 08:12+09'),
  (1, 1, '2026-12-30 20:00+09', 'MISSED', NULL),
  (1, 1, '2026-12-31 08:00+09', 'TAKEN',  '2026-12-31 07:58+09');
