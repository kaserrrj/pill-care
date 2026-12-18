-- 달력 화면: 날짜별 달성률 (사용자 1, 12월)
SELECT (scheduled_at AT TIME ZONE 'Asia/Seoul')::date AS day,
       count(*) FILTER (WHERE status = 'TAKEN') AS taken,
       count(*)                                  AS total,
       round(100.0 * count(*) FILTER (WHERE status = 'TAKEN') / count(*)) AS rate
FROM intake_record
WHERE user_id = 1
  AND scheduled_at >= '2026-12-01 00:00+09' AND scheduled_at < '2027-01-01 00:00+09'
GROUP BY day
ORDER BY day;

-- 공유: 사용자 2가 볼 수 있는 사람 목록 (본인 포함)
SELECT u.id, u.nickname
FROM app_user u
WHERE u.id = 2
   OR u.id IN (SELECT owner_user_id FROM share_permission WHERE viewer_user_id = 2);
