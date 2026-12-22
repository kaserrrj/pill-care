-- 달력 화면(S05): 날짜별 달성률 (사용자 1, 12월)
-- 삭제한 약의 지난 기록도 포함하고, 되돌린 기록(deleted_at 있음)만 빼요
SELECT (scheduled_at AT TIME ZONE 'Asia/Seoul')::date AS day,
       count(*) FILTER (WHERE status = 'TAKEN') AS taken,
       count(*)                                  AS total,
       round(100.0 * count(*) FILTER (WHERE status = 'TAKEN') / count(*)) AS rate
FROM intake_record
WHERE user_id = 1
  AND deleted_at IS NULL
  AND scheduled_at >= '2026-12-01 00:00+09' AND scheduled_at < '2027-01-01 00:00+09'
GROUP BY day
ORDER BY day;

-- 공유: 사용자 2가 볼 수 있는 사람 목록 (본인 포함, 공유를 끊은 줄은 빼기)
SELECT u.id, u.nickname
FROM app_user u
WHERE u.deleted_at IS NULL
  AND (u.id = 2
       OR u.id IN (SELECT owner_user_id FROM share_permission
                   WHERE viewer_user_id = 2 AND deleted_at IS NULL));
