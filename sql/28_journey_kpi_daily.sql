SELECT
    LTRIM(RTRIM(REPLACE(REPLACE(j.JourneyName, NCHAR(9), ' '), NCHAR(160), ' '))) AS JourneyName,
    CONVERT(char(10), CAST(TODATETIMEOFFSET(s.EventDate, '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2), 120) AS SendDay,
    LEFT(LTRIM(RTRIM(REPLACE(REPLACE(j.JourneyName, NCHAR(9), ' '), NCHAR(160), ' '))), 3)                          AS Category,
    COUNT(*)                                        AS Sends,
    COUNT(b.SubscriberKey)                           AS Bounces,
    SUM(CASE WHEN b.BounceCategory LIKE 'Hard%' THEN 1 ELSE 0 END)   AS HardBounces,
    COUNT(o.SubscriberKey)                           AS Opens,
    COUNT(c.SubscriberKey)                           AS UniqueClicks,
    COUNT(u.SubscriberKey)                           AS Unsubscribes,
    COUNT(cp.SubscriberKey)                          AS Complaints
FROM _Sent s
JOIN _JourneyActivity ja
     ON  ja.JourneyActivityObjectID = s.TriggererSendDefinitionObjectID
JOIN _Journey j
     ON  j.VersionID = ja.VersionID
LEFT JOIN _Bounce b       ON b.JobID=s.JobID  AND b.ListID=s.ListID  AND b.BatchID=s.BatchID  AND b.SubscriberKey=s.SubscriberKey  AND b.IsUnique=1 AND b.EventDate >= DATEADD(day, -47, GETDATE())
LEFT JOIN _Open o         ON o.JobID=s.JobID  AND o.ListID=s.ListID  AND o.BatchID=s.BatchID  AND o.SubscriberKey=s.SubscriberKey  AND o.IsUnique=1 AND o.EventDate >= DATEADD(day, -47, GETDATE())
LEFT JOIN _Click c        ON c.JobID=s.JobID  AND c.ListID=s.ListID  AND c.BatchID=s.BatchID  AND c.SubscriberKey=s.SubscriberKey  AND c.IsUnique=1 AND c.EventDate >= DATEADD(day, -47, GETDATE())
LEFT JOIN _Unsubscribe u  ON u.JobID=s.JobID  AND u.ListID=s.ListID  AND u.BatchID=s.BatchID  AND u.SubscriberKey=s.SubscriberKey  AND u.IsUnique=1 AND u.EventDate >= DATEADD(day, -47, GETDATE())
LEFT JOIN _Complaint cp   ON cp.JobID=s.JobID AND cp.ListID=s.ListID AND cp.BatchID=s.BatchID AND cp.SubscriberKey=s.SubscriberKey AND cp.IsUnique=1 AND cp.EventDate >= DATEADD(day, -47, GETDATE())
WHERE s.EventDate >= DATEADD(day, -47, GETDATE())
  AND CONVERT(char(10), CAST(TODATETIMEOFFSET(s.EventDate, '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2), 120)
      >= CONVERT(char(10), DATEADD(day, -45, CAST(TODATETIMEOFFSET(GETDATE(), '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2)), 120)
  AND CONVERT(char(10), CAST(TODATETIMEOFFSET(s.EventDate, '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2), 120)
      < CONVERT(char(10), CAST(TODATETIMEOFFSET(GETDATE(), '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2), 120)
  AND (j.JourneyName LIKE 'MKT[_]%' OR j.JourneyName LIKE 'O__[_]%' OR j.JourneyName LIKE ' MKT[_]%' OR j.JourneyName LIKE ' O__[_]%' OR j.JourneyName LIKE NCHAR(9) + 'MKT[_]%' OR j.JourneyName LIKE NCHAR(9) + 'O__[_]%')
GROUP BY LTRIM(RTRIM(REPLACE(REPLACE(j.JourneyName, NCHAR(9), ' '), NCHAR(160), ' '))), CONVERT(char(10), CAST(TODATETIMEOFFSET(s.EventDate, '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2), 120), LEFT(LTRIM(RTRIM(REPLACE(REPLACE(j.JourneyName, NCHAR(9), ' '), NCHAR(160), ' '))), 3)
