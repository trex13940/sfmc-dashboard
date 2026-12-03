SELECT
    z.LeadId AS LeadId,
    CONVERT(char(7), CAST(TODATETIMEOFFSET(z.CreatedDate, '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2), 120) AS Month,
    z.Status AS Status,
    ISNULL(z.OGroup, z.AnyGroup) AS LeadGroup,
    z.OKind AS OriginKind,
    z.OJourney AS OriginJourney,
    z.OEv AS OriginEvidence,
    z.KJourney AS ClickJourney,
    z.KEv AS ClickEvidence,
    z.MCount AS MarketingCandidates,
    z.MClicked AS ClickedCandidates,
    CASE WHEN z.OJourney IS NULL THEN 'No origin'
         WHEN z.KJob = z.OJob THEN 'Same email'
         ELSE 'Other email' END AS Change
FROM (SELECT y.LeadId AS LeadId, MAX(y.CreatedDate) AS CreatedDate, MAX(y.Status) AS Status, MAX(y.PageOrigin) AS PageOrigin, MAX(y.LeadGroup) AS AnyGroup,
           MAX(y.SubFound) AS SubFound, MAX(y.SendsCand) AS SendsCand, MAX(y.SendsProd) AS SendsProd, MAX(y.SendsKind) AS SendsKind,
           MAX(CASE WHEN y.rnO = 1 AND y.Kind IS NOT NULL THEN y.JourneyName END) AS OJourney,
           MAX(CASE WHEN y.rnO = 1 AND y.Kind IS NOT NULL THEN y.JProd END) AS OProd,
           MAX(CASE WHEN y.rnO = 1 AND y.Kind IS NOT NULL THEN y.Kind END) AS OKind,
           MAX(CASE WHEN y.rnO = 1 AND y.Kind IS NOT NULL THEN y.EventDate END) AS OSend,
           MAX(CASE WHEN y.rnO = 1 AND y.Kind IS NOT NULL THEN y.LeadGroup END) AS OGroup,
           MAX(CASE WHEN y.rnO = 1 AND y.Kind IS NOT NULL THEN y.SendSub END) AS OSub,
           MAX(CASE WHEN y.rnO = 1 AND y.Kind IS NOT NULL THEN y.JobID END) AS OJob,
           MAX(CASE WHEN y.rnO = 1 AND y.Kind IS NOT NULL THEN y.ListID END) AS OList,
           MAX(CASE WHEN y.rnO = 1 AND y.Kind IS NOT NULL THEN y.BatchID END) AS OBatch,
           MAX(CASE WHEN y.rnO = 1 AND y.Kind IS NOT NULL THEN y.Ev END) AS OEv,
           MAX(CASE WHEN y.rnK = 1 AND y.Kind IS NOT NULL THEN y.JourneyName END) AS KJourney,
           MAX(CASE WHEN y.rnK = 1 AND y.Kind IS NOT NULL THEN y.Ev END) AS KEv,
           MAX(CASE WHEN y.rnK = 1 AND y.Kind IS NOT NULL THEN y.JobID END) AS KJob,
           MAX(y.MCount) AS MCount, MAX(y.MClicked) AS MClicked,
           MAX(CASE WHEN y.rnC = 1 AND y.KindC = 1 THEN y.JourneyName END) AS CJourney,
           MAX(CASE WHEN y.rnC = 1 AND y.KindC = 1 THEN y.EventDate END) AS CSend,
           MAX(CASE WHEN y.rnC = 1 AND y.KindC = 1 THEN y.JobID END) AS CJob
    FROM (SELECT w.*,
           ROW_NUMBER() OVER (PARTITION BY w.LeadId ORDER BY CASE WHEN w.Kind = 'M' THEN 0 WHEN w.Kind = 'T' THEN 1 ELSE 2 END,
                                                            CASE WHEN w.Kind = 'M' THEN w.EventDate END DESC,
                                                            CASE WHEN w.Kind = 'T' THEN w.EventDate END ASC) AS rnO,
           ROW_NUMBER() OVER (PARTITION BY w.LeadId ORDER BY CASE WHEN w.Kind = 'M' THEN 0 WHEN w.Kind = 'T' THEN 1 ELSE 2 END, w.Ev DESC,
                                                            CASE WHEN w.Kind = 'M' THEN w.EventDate END DESC,
                                                            CASE WHEN w.Kind = 'T' THEN w.EventDate END ASC) AS rnK,
           SUM(CASE WHEN w.Kind = 'M' THEN 1 ELSE 0 END) OVER (PARTITION BY w.LeadId) AS MCount,
           SUM(CASE WHEN w.Kind = 'M' AND w.Ev > 0 THEN 1 ELSE 0 END) OVER (PARTITION BY w.LeadId) AS MClicked,
           ROW_NUMBER() OVER (PARTITION BY w.LeadId ORDER BY CASE WHEN w.KindC = 1 THEN 0 ELSE 1 END, w.EventDate DESC) AS rnC,
           SUM(w.Cand) OVER (PARTITION BY w.LeadId) AS SendsCand,
           SUM(w.ProdOk) OVER (PARTITION BY w.LeadId) AS SendsProd,
           SUM(CASE WHEN w.Kind IS NULL THEN 0 ELSE 1 END) OVER (PARTITION BY w.LeadId) AS SendsKind
    FROM (SELECT v.*,
                 CASE WHEN v.JourneyName IS NULL THEN 0
                      WHEN v.ProdOk = 0 THEN 0
                      WHEN v.EventDate > CASE WHEN v.Status = 'Signed' AND v.LastModifiedDate > v.CreatedDate AND v.LastModifiedDate < v.SignCap THEN v.LastModifiedDate ELSE v.SignCap END THEN 0
                      WHEN v.JourneyName LIKE 'MKT[_]XSELL[_]%' OR v.JourneyName LIKE 'MKT[_]PROMO[_]%' OR v.JourneyName LIKE 'MKT[_]NEWS[_]%' OR v.JourneyName LIKE 'OCX[_]XSELL[_]%' THEN 1
                      WHEN (v.JourneyName LIKE 'OCL[_]%' OR v.JourneyName LIKE 'ODO[_]%' OR v.JourneyName LIKE 'ODD[_]OFF[_]%') AND v.EventDate >= DATEADD(hour, -1, v.CreatedDate) THEN 1
                      ELSE 0 END AS KindC
          FROM (SELECT u.*,
                       CASE WHEN u.FirstOffer IS NOT NULL AND DATEADD(day, 56, u.FirstOffer) > DATEADD(day, 70, u.CreatedDate) THEN DATEADD(day, 56, u.FirstOffer)
                            ELSE DATEADD(day, 70, u.CreatedDate) END AS SignCap
                FROM (SELECT x.*,
                             MIN(CASE WHEN x.IsOffer = 1 AND x.ProdOk = 1 AND x.EventDate <= DATEADD(day, 70, x.CreatedDate) THEN x.EventDate END) OVER (PARTITION BY x.LeadId) AS FirstOffer
                      FROM (SELECT l.Id AS LeadId, l.Email AS Email, l.Status AS Status, l.CreatedDate AS CreatedDate, l.Page_Origin__c AS PageOrigin,
               ISNULL(lm.ProductGroup, 'OTHER') AS LeadGroup,
               CASE WHEN sub.SubscriberKey IS NULL THEN 0 ELSE 1 END AS SubFound,
               CASE WHEN j.JourneyName IS NULL THEN 0 ELSE 1 END AS Cand,
               CASE WHEN j.JourneyName IS NOT NULL AND (j.Prod = 'ALL' OR j.JGroup = ISNULL(lm.ProductGroup, 'OTHER')) THEN 1 ELSE 0 END AS ProdOk,
               CASE WHEN j.JourneyName IS NULL THEN NULL
                    WHEN NOT (j.Prod = 'ALL' OR j.JGroup = ISNULL(lm.ProductGroup, 'OTHER')) THEN NULL
                    WHEN (j.JourneyName LIKE 'MKT[_]XSELL[_]%' OR j.JourneyName LIKE 'MKT[_]PROMO[_]%' OR j.JourneyName LIKE 'MKT[_]NEWS[_]%' OR j.JourneyName LIKE 'OCX[_]XSELL[_]%') AND j.EventDate <= l.CreatedDate THEN 'M'
                    WHEN (j.JourneyName LIKE 'OCL[_]%' OR j.JourneyName LIKE 'ODO[_]%' OR j.JourneyName LIKE 'ODD[_]OFF[_]%') AND j.EventDate >= DATEADD(hour, -1, l.CreatedDate) AND j.EventDate <= DATEADD(day, 30, l.CreatedDate) THEN 'T'
                    ELSE NULL END AS Kind,
               CASE WHEN j.JourneyName LIKE 'ODD[_]OFF[_]%' THEN 1 ELSE 0 END AS IsOffer,
               l.LastModifiedDate AS LastModifiedDate,
               j.EventDate AS EventDate, j.JobID AS JobID, j.ListID AS ListID, j.BatchID AS BatchID, j.SubscriberKey AS SendSub,
               j.JourneyName AS JourneyName, j.Prod AS JProd,
               CASE WHEN j.FirstClick IS NULL OR j.FirstClick > l.CreatedDate THEN 0
                    WHEN j.FunnelProds LIKE '%|' + ISNULL(lm.ProductGroup, 'OTHER') + '|%' THEN 4
                    WHEN j.PageProds LIKE '%|' + ISNULL(lm.ProductGroup, 'OTHER') + '|%' THEN 3
                    WHEN j.FunnelProds IS NULL AND j.PageProds IS NULL THEN 2
                    ELSE 1 END AS Ev
        FROM (SELECT Id, Email, Status, CreatedDate, LastModifiedDate, Page_Origin__c
              FROM Lead_Salesforce_1
              WHERE CreatedDate >= '20260831 16:00:00' AND CreatedDate < '20260930 16:00:00'
                AND Email LIKE '_%@_%._%' AND Email NOT LIKE '% %' AND Email NOT LIKE '%@%@%' AND Email NOT LIKE '%..%' AND Email NOT LIKE '%@.%' AND Email NOT LIKE '%.@%' AND Email NOT LIKE '.%' AND Email NOT LIKE '%.' AND Email NOT LIKE '%@belfius.be' AND Email NOT LIKE '%@belins.be' AND Email NOT LIKE '%@belfiusdirect.be' AND Email NOT LIKE '%@coronadirect.be' AND Email NOT LIKE '%@%.belfius.be' AND Email NOT LIKE '%@%.belins.be' AND Email NOT LIKE '%@%.belfiusdirect.be' AND Email NOT LIKE '%@%.coronadirect.be') l
        LEFT JOIN DASH_Product_Map lm ON lm.Source = 'LEAD' AND UPPER(l.Page_Origin__c) LIKE lm.Value
        LEFT JOIN _Subscribers sub ON sub.EmailAddress = l.Email
        LEFT JOIN (SELECT s.SubscriberKey AS SubscriberKey, s.EventDate AS EventDate, s.JobID AS JobID, s.ListID AS ListID, s.BatchID AS BatchID,
                          j0.JourneyName AS JourneyName, j0.Prod AS Prod, j0.JGroup AS JGroup,
                          ck.FirstClick AS FirstClick, ck.FunnelProds AS FunnelProds, ck.PageProds AS PageProds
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
                   LEFT JOIN (SELECT t.JobID AS JobID, t.ListID AS ListID, t.BatchID AS BatchID, t.SubscriberKey AS SubscriberKey,
                          MIN(t.EventDate) AS FirstClick,
                          '|' + STRING_AGG(CASE WHEN t.LKind = 'F' THEN t.LProd END, '|') + '|' AS FunnelProds,
                          '|' + STRING_AGG(CASE WHEN t.LKind = 'P' THEN t.LProd END, '|') + '|' AS PageProds
                   FROM (SELECT c.JobID AS JobID, c.ListID AS ListID, c.BatchID AS BatchID, c.SubscriberKey AS SubscriberKey, c.EventDate AS EventDate, r.LKind AS LKind, r.LProd AS LProd,
                                ROW_NUMBER() OVER (PARTITION BY c.JobID, c.ListID, c.BatchID, c.SubscriberKey, c.EventDate, c.URL ORDER BY LEN(r.Pat) DESC) AS rk
                         FROM _Click c
                         LEFT JOIN (SELECT q.Pat AS Pat,
                                           CASE WHEN q.Nm LIKE 'Funnel(%)' THEN 'F' WHEN q.Nm LIKE 'PageProduit(%)' THEN 'P' END AS LKind,
                                           UPPER(SUBSTRING(q.Nm, CHARINDEX('(', q.Nm) + 1, CHARINDEX(')', q.Nm) - CHARINDEX('(', q.Nm) - 1)) AS LProd
                                    FROM (SELECT LOWER(REPLACE(LEFT(Value, CHARINDEX(' => ', Value) - 1), '*', '%')) AS Pat, SUBSTRING(Value, CHARINDEX(' => ', Value) + 4, 200) AS Nm
                                          FROM DASH_Config WHERE ConfigKey LIKE 'linkmap[_]%' AND CHARINDEX(' => ', Value) > 0) q) r
                                ON LOWER(CASE WHEN CHARINDEX('?', c.URL) > 0 THEN LEFT(c.URL, CHARINDEX('?', c.URL) - 1) ELSE c.URL END) LIKE '%' + r.Pat + '%'
                         WHERE c.EventDate >= '20260731 00:00:00' AND c.IsUnique = 1
                           AND c.SubscriberKey IN (SELECT sb.SubscriberKey FROM _Subscribers sb
                                            WHERE sb.EmailAddress IN (SELECT ld.Email FROM Lead_Salesforce_1 ld WHERE ld.CreatedDate >= '20260831 16:00:00' AND ld.CreatedDate < '20260930 16:00:00' AND ld.Email LIKE '_%@_%._%' AND ld.Email NOT LIKE '% %' AND ld.Email NOT LIKE '%@%@%' AND ld.Email NOT LIKE '%..%' AND ld.Email NOT LIKE '%@.%' AND ld.Email NOT LIKE '%.@%' AND ld.Email NOT LIKE '.%' AND ld.Email NOT LIKE '%.' AND ld.Email NOT LIKE '%@belfius.be' AND ld.Email NOT LIKE '%@belins.be' AND ld.Email NOT LIKE '%@belfiusdirect.be' AND ld.Email NOT LIKE '%@coronadirect.be' AND ld.Email NOT LIKE '%@%.belfius.be' AND ld.Email NOT LIKE '%@%.belins.be' AND ld.Email NOT LIKE '%@%.belfiusdirect.be' AND ld.Email NOT LIKE '%@%.coronadirect.be'))) t
                   WHERE t.rk = 1
                   GROUP BY t.JobID, t.ListID, t.BatchID, t.SubscriberKey) ck
                ON ck.JobID = s.JobID AND ck.ListID = s.ListID AND ck.BatchID = s.BatchID AND ck.SubscriberKey = s.SubscriberKey
                   WHERE s.EventDate >= '20260731 00:00:00'
                     AND s.SubscriberKey IN (SELECT sb.SubscriberKey FROM _Subscribers sb
                                            WHERE sb.EmailAddress IN (SELECT ld.Email FROM Lead_Salesforce_1 ld WHERE ld.CreatedDate >= '20260831 16:00:00' AND ld.CreatedDate < '20260930 16:00:00' AND ld.Email LIKE '_%@_%._%' AND ld.Email NOT LIKE '% %' AND ld.Email NOT LIKE '%@%@%' AND ld.Email NOT LIKE '%..%' AND ld.Email NOT LIKE '%@.%' AND ld.Email NOT LIKE '%.@%' AND ld.Email NOT LIKE '.%' AND ld.Email NOT LIKE '%.' AND ld.Email NOT LIKE '%@belfius.be' AND ld.Email NOT LIKE '%@belins.be' AND ld.Email NOT LIKE '%@belfiusdirect.be' AND ld.Email NOT LIKE '%@coronadirect.be' AND ld.Email NOT LIKE '%@%.belfius.be' AND ld.Email NOT LIKE '%@%.belins.be' AND ld.Email NOT LIKE '%@%.belfiusdirect.be' AND ld.Email NOT LIKE '%@%.coronadirect.be'))) j
               ON j.SubscriberKey = sub.SubscriberKey
              AND j.EventDate > DATEADD(day, -30, l.CreatedDate)
              AND j.EventDate <= DATEADD(day, 126, l.CreatedDate)) x) u) v) w) y
    GROUP BY y.LeadId) z
