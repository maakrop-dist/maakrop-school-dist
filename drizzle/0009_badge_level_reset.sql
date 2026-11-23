DELETE FROM "student_badge"
WHERE "badge_key" IN (
'first_point',
'points_100',
'points_500',
'points_1000',
'streak_5',
'streak_15',
'streak_30',
'submit_streak_5',
'present_30',
'submit_20'
);
