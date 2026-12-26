-- 01. Les 5 arrêtés de catastrophe naturelle liés aux inondations les plus récents
-- Écrite par Lou-Leila Moll (module 3)
SELECT risque, date_arrete
FROM catnat
WHERE est_inondation
ORDER BY date_arrete DESC
LIMIT 5;
