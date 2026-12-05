SELECT s.SubscriberID AS SubID,
       s.EventDate AS EventDate,
       s.JobID AS JobID,
       s.ListID AS ListID,
       s.BatchID AS BatchID,
       j0.JourneyName AS JourneyName,
       j0.Prod AS Prod,
       j0.JGroup AS JGroup
FROM _Sent s
JOIN _JourneyActivity ja ON ja.JourneyActivityObjectID = s.TriggererSendDefinitionObjectID
JOIN (SELECT e.VersionID AS VersionID, e.JourneyName AS JourneyName, e.Prod AS Prod, pm.ProductGroup AS JGroup
        FROM (SELECT d2.VersionID AS VersionID, d2.JourneyName AS JourneyName,
               CASE WHEN UPPER(SUBSTRING(d2.JourneyName, d2.p2 + 1, d2.p3 - d2.p2 - 1)) = 'BIKE' THEN 'BIK'
                    ELSE UPPER(SUBSTRING(d2.JourneyName, d2.p2 + 1, d2.p3 - d2.p2 - 1)) END AS Prod
        FROM (SELECT d1.VersionID, d1.JourneyName, d1.p2, CHARINDEX('_', d1.JourneyName, d1.p2 + 1) AS p3
              FROM (SELECT d0.VersionID, d0.JourneyName, CHARINDEX('_', d0.JourneyName, d0.p1 + 1) AS p2
                    FROM (SELECT VersionID, LTRIM(RTRIM(REPLACE(REPLACE(JourneyName, NCHAR(9), ' '), NCHAR(160), ' '))) AS JourneyName, CHARINDEX('_', LTRIM(RTRIM(REPLACE(REPLACE(JourneyName, NCHAR(9), ' '), NCHAR(160), ' ')))) AS p1
                          FROM _Journey
                          WHERE (JourneyName LIKE 'MKT[_]XSELL[_]%' OR JourneyName LIKE ' ' + 'MKT[_]XSELL[_]%' OR JourneyName LIKE NCHAR(9) + 'MKT[_]XSELL[_]%' OR JourneyName LIKE 'MKT[_]PROMO[_]%' OR JourneyName LIKE ' ' + 'MKT[_]PROMO[_]%' OR JourneyName LIKE NCHAR(9) + 'MKT[_]PROMO[_]%' OR JourneyName LIKE 'MKT[_]NEWS[_]%' OR JourneyName LIKE ' ' + 'MKT[_]NEWS[_]%' OR JourneyName LIKE NCHAR(9) + 'MKT[_]NEWS[_]%' OR JourneyName LIKE 'ODO[_]%' OR JourneyName LIKE ' ' + 'ODO[_]%' OR JourneyName LIKE NCHAR(9) + 'ODO[_]%' OR JourneyName LIKE 'OCL[_]%' OR JourneyName LIKE ' ' + 'OCL[_]%' OR JourneyName LIKE NCHAR(9) + 'OCL[_]%' OR JourneyName LIKE 'ODD[_]OFF[_]%' OR JourneyName LIKE ' ' + 'ODD[_]OFF[_]%' OR JourneyName LIKE NCHAR(9) + 'ODD[_]OFF[_]%' OR JourneyName LIKE 'OCX[_]XSELL[_]%' OR JourneyName LIKE ' ' + 'OCX[_]XSELL[_]%' OR JourneyName LIKE NCHAR(9) + 'OCX[_]XSELL[_]%')) d0
                    WHERE d0.p1 > 0) d1
              WHERE d1.p2 > 0) d2
        WHERE d2.p3 > d2.p2) e
        LEFT JOIN DASH_Product_Map pm ON pm.Source = 'EMAIL'
                                     AND UPPER(e.Prod + '|' + e.JourneyName) LIKE pm.Value
                                     AND LEN(pm.Value) = (SELECT MAX(LEN(p2.Value)) FROM DASH_Product_Map p2
                                                          WHERE p2.Source = 'EMAIL' AND UPPER(e.Prod + '|' + e.JourneyName) LIKE p2.Value)) j0 ON j0.VersionID = ja.VersionID
WHERE s.EventDate >= DATEADD(day, -31, DATEADD(month, DATEDIFF(month, 0, GETDATE()) - 3, 0))
  AND s.SubscriberID IN (SELECT cl.SubID FROM DASH_Conv_Leads cl WHERE cl.SubID IS NOT NULL)
