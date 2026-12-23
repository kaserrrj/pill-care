-- 화면 숫자와 맞는지 확인하는 쿼리. 실행: docker exec -i pill-postgres psql -U pill -d pillcare < design/check.sql
-- 맨 끝 INSERT는 중복을 막는지 보는 것이라 에러가 나야 정상이에요
-- S06 12/30 달성률 (지난 일정 기록도 그대로)
SELECT count(*) FILTER (WHERE status='TAKEN') AS taken, count(*) AS total,
       round(100.0*count(*) FILTER (WHERE status='TAKEN')/count(*)) AS rate
FROM intake_record WHERE user_id=1 AND deleted_at IS NULL AND (scheduled_at AT TIME ZONE 'Asia/Seoul')::date = '2026-12-30';
-- S02 12/31 오늘 목록 (새 일정 21:00 반영, 비타민D 목요일)
SELECT t.time_of_day, m.name, s.dose_qty, s.meal_timing
FROM medication m JOIN medication_schedule s ON s.medication_id=m.id JOIN schedule_time t ON t.schedule_id=s.id
WHERE m.user_id=1 AND m.deleted_at IS NULL AND s.deleted_at IS NULL AND t.deleted_at IS NULL AND s.start_date<=date '2026-12-31' AND (s.end_date IS NULL OR s.end_date>=date '2026-12-31')
  AND (t.weekday IS NULL OR t.weekday=extract(dow FROM date '2026-12-31')) ORDER BY t.time_of_day;
-- S03 위장약 '7일분 중 몇 일째'
SELECT m.name, date '2026-12-31' - s.start_date + 1 AS day_no, s.end_date - s.start_date + 1 AS days
FROM medication m JOIN medication_schedule s ON s.medication_id=m.id WHERE m.id=2;

-- 변경 이력: 고친 기록, 일정 끝내기, 지운 약
SELECT table_name, row_id, action, changed_by, before_data, after_data
FROM change_history ORDER BY id;
-- S06 12/30 상세: 삭제한 약이어도 지난 기록과 이름이 보이는지 (혈압약을 지웠다고 치고 확인 후 되돌림)
BEGIN;
UPDATE medication SET deleted_at = now(), deleted_by = 1 WHERE id = 1;
SELECT to_char(r.scheduled_at AT TIME ZONE 'Asia/Seoul', 'HH24:MI') AS at, m.name, r.status,
       m.deleted_at IS NOT NULL AS med_deleted
FROM intake_record r JOIN medication_schedule s ON s.id = r.schedule_id JOIN medication m ON m.id = s.medication_id
WHERE r.user_id = 1 AND r.deleted_at IS NULL AND (r.scheduled_at AT TIME ZONE 'Asia/Seoul')::date = '2026-12-30'
ORDER BY r.scheduled_at;
ROLLBACK;
-- S02 묶음 보기: 같은 묶음 + 같은 시각은 한 줄로 (12/21, 감기 2개)
SELECT t.time_of_day, coalesce(p.name, m.name) AS title, count(*) AS med_count,
       count(r.id) FILTER (WHERE r.status = 'TAKEN') AS taken
FROM medication m
JOIN medication_schedule s ON s.medication_id = m.id AND s.deleted_at IS NULL
JOIN schedule_time t       ON t.schedule_id = s.id AND t.deleted_at IS NULL
LEFT JOIN prescription p   ON p.id = m.prescription_id
LEFT JOIN intake_record r  ON r.schedule_id = s.id AND r.deleted_at IS NULL
                          AND r.scheduled_at = (date '2026-12-21' + t.time_of_day) AT TIME ZONE 'Asia/Seoul'
WHERE m.user_id = 1 AND m.deleted_at IS NULL
  AND s.start_date <= date '2026-12-21' AND (s.end_date IS NULL OR s.end_date >= date '2026-12-21')
  AND (t.weekday IS NULL OR t.weekday = extract(dow FROM date '2026-12-21'))
GROUP BY t.time_of_day, coalesce(p.id::text, 'm' || m.id), coalesce(p.name, m.name)
ORDER BY t.time_of_day;
-- S03 묶음 목록: 묶음마다 약 수와 끝나는 날
SELECT p.name, p.hospital, p.prescribed_on, count(DISTINCT m.id) AS meds, max(s.end_date) AS ends
FROM prescription p
JOIN medication m          ON m.prescription_id = p.id AND m.deleted_at IS NULL
JOIN medication_schedule s ON s.medication_id = m.id AND s.deleted_at IS NULL
WHERE p.user_id = 1 AND p.deleted_at IS NULL
GROUP BY p.id ORDER BY p.prescribed_on DESC;
-- 삭제한 약은 목록에서 빠지는지 (살아 있는 약 5개: 혈압약·위장약·비타민D·콧물약·기침약)
SELECT count(*) AS live_meds FROM medication WHERE user_id = 1 AND deleted_at IS NULL;
-- 같은 회차를 살아 있는 줄로 두 번 넣으면 막히는지 (에러가 나야 정상)
INSERT INTO intake_record (user_id, schedule_id, scheduled_at, status, taken_at) VALUES (1, 2, '2026-12-30 18:30+09', 'SKIPPED', NULL);
