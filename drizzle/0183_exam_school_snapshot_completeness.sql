INSERT INTO school_subscription_feature_entitlement (subscription_id, feature_id, state)
SELECT existing.subscription_id, fd.id, 'off'
FROM (SELECT DISTINCT subscription_id FROM school_subscription_feature_entitlement) AS existing
CROSS JOIN feature_definition fd
WHERE fd.key IN ('ai.tier_light', 'ai.tier_economy', 'ai.tier_max')
ON CONFLICT (subscription_id, feature_id) DO NOTHING;
