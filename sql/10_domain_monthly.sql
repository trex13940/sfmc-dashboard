SELECT
    s.Domain AS Domain,
    CONVERT(char(7), CAST(TODATETIMEOFFSET(s.EventDate, '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2), 120) AS [Month],
    COUNT(*) AS Sends,
    COUNT(b.SubscriberKey) AS Bounces,
    SUM(CASE WHEN b.BounceCategory LIKE 'Hard%' THEN 1 ELSE 0 END)   AS HardBounces,
    COUNT(cp.SubscriberKey) AS Complaints
FROM _Sent s
JOIN _JourneyActivity ja ON ja.JourneyActivityObjectID = s.TriggererSendDefinitionObjectID
JOIN (SELECT VersionID, VersionNumber, LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(REPLACE(JourneyName, NCHAR(9), ' '), NCHAR(10), ' '), NCHAR(13), ' '), NCHAR(160), ' '))) AS JourneyName FROM _Journey) j ON j.VersionID = ja.VersionID
LEFT JOIN _Bounce b ON b.JobID=s.JobID AND b.ListID=s.ListID AND b.BatchID=s.BatchID AND b.SubscriberKey=s.SubscriberKey AND b.IsUnique=1
LEFT JOIN _Complaint cp ON cp.JobID=s.JobID AND cp.ListID=s.ListID AND cp.BatchID=s.BatchID AND cp.SubscriberKey=s.SubscriberKey AND cp.IsUnique=1
WHERE s.EventDate >= DATEADD(month, DATEDIFF(month, 0, GETDATE()) - 2, 0)
  AND CONVERT(char(7), CAST(TODATETIMEOFFSET(s.EventDate, '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2), 120) >= CONVERT(char(7), DATEADD(month, -1, CAST(TODATETIMEOFFSET(GETDATE(), '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2)), 120)
  AND (j.JourneyName LIKE 'MKT[_]%' OR j.JourneyName LIKE 'O__[_]%')
  AND s.Domain IS NOT NULL
GROUP BY s.Domain, CONVERT(char(7), CAST(TODATETIMEOFFSET(s.EventDate, '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2), 120)
HAVING COUNT(*) >= 20
