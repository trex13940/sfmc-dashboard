SELECT
    z.LeadId AS LeadId,
    ISNULL(z.OJourney, '(no email)') AS JourneyName,
    CASE WHEN z.OJourney IS NULL THEN 'N/A' ELSE LEFT(z.OJourney, 3) END AS Category,
    CONVERT(char(7), CAST(TODATETIMEOFFSET(ISNULL(z.OSend, z.CreatedDate), '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2), 120) AS SendMonth,
    CONVERT(char(10), CAST(TODATETIMEOFFSET(ISNULL(z.OSend, z.CreatedDate), '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2), 120) AS SendDate,
    CONVERT(char(10), CAST(TODATETIMEOFFSET(z.CreatedDate, '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2), 120) AS LeadCreatedDate,
    z.Status AS LeadStatus,
    CASE WHEN z.Status = 'Signed' THEN 1 ELSE 0 END AS IsConverted,
    CASE WHEN z.OSend IS NULL THEN 0 ELSE ABS(DATEDIFF(day, CAST(CAST(TODATETIMEOFFSET(z.OSend, '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2) AS date), CAST(CAST(TODATETIMEOFFSET(z.CreatedDate, '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2) AS date))) END AS DaysToLead,
    CASE WHEN o.SubscriberID IS NOT NULL THEN 1 ELSE 0 END AS Opened,
    CASE WHEN c.SubscriberID IS NOT NULL THEN 1 ELSE 0 END AS Clicked,
    ISNULL(z.OProd, 'N/A') AS Product,
    ISNULL(z.OGroup, z.AnyGroup) AS LeadProduct,
    ojb.EmailName AS EmailName,
    ISNULL(z.OKind, 'N') AS OriginKind,
    CASE WHEN z.Status = 'Signed' THEN z.CJourney END AS ConvJourney,
    CASE WHEN z.Status = 'Signed' THEN cjb.EmailName END AS ConvEmailName,
    CASE WHEN z.Status = 'Signed' AND z.CSend IS NOT NULL THEN CONVERT(char(7), CAST(TODATETIMEOFFSET(z.CSend, '-06:00') AT TIME ZONE 'Central European Standard Time' AS datetime2), 120) END AS ConvSendMonth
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
           MAX(CASE WHEN y.rnC = 1 AND y.KindC = 1 THEN y.JourneyName END) AS CJourney,
           MAX(CASE WHEN y.rnC = 1 AND y.KindC = 1 THEN y.EventDate END) AS CSend,
           MAX(CASE WHEN y.rnC = 1 AND y.KindC = 1 THEN y.JobID END) AS CJob
    FROM (SELECT w.*,
           ROW_NUMBER() OVER (PARTITION BY w.LeadId ORDER BY CASE WHEN w.Kind = 'M' THEN 0 WHEN w.Kind = 'T' THEN 1 ELSE 2 END,
                                                            CASE WHEN w.Kind = 'M' THEN w.EventDate END DESC,
                                                            CASE WHEN w.Kind = 'T' THEN w.EventDate END ASC) AS rnO,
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
                      FROM (SELECT l.LeadId AS LeadId, l.Email AS Email, l.Status AS Status, l.CreatedDate AS CreatedDate, l.PageOrigin AS PageOrigin,
               l.LeadGroup AS LeadGroup,
               l.SubFound AS SubFound,
               CASE WHEN j.JourneyName IS NULL THEN 0 ELSE 1 END AS Cand,
               CASE WHEN j.JourneyName IS NOT NULL AND (j.Prod = 'ALL' OR j.JGroup = l.LeadGroup) THEN 1 ELSE 0 END AS ProdOk,
               CASE WHEN j.JourneyName IS NULL THEN NULL
                    WHEN NOT (j.Prod = 'ALL' OR j.JGroup = l.LeadGroup) THEN NULL
                    WHEN (j.JourneyName LIKE 'MKT[_]XSELL[_]%' OR j.JourneyName LIKE 'MKT[_]PROMO[_]%' OR j.JourneyName LIKE 'MKT[_]NEWS[_]%' OR j.JourneyName LIKE 'OCX[_]XSELL[_]%') AND j.EventDate <= l.CreatedDate THEN 'M'
                    WHEN (j.JourneyName LIKE 'OCL[_]%' OR j.JourneyName LIKE 'ODO[_]%' OR j.JourneyName LIKE 'ODD[_]OFF[_]%') AND j.EventDate >= DATEADD(hour, -1, l.CreatedDate) AND j.EventDate <= DATEADD(day, 30, l.CreatedDate) THEN 'T'
                    ELSE NULL END AS Kind,
               CASE WHEN j.JourneyName LIKE 'ODD[_]OFF[_]%' THEN 1 ELSE 0 END AS IsOffer,
               l.LastModifiedDate AS LastModifiedDate,
               j.EventDate AS EventDate, j.JobID AS JobID, j.ListID AS ListID, j.BatchID AS BatchID, j.SubID AS SendSub,
               j.JourneyName AS JourneyName, j.Prod AS JProd
        FROM DASH_Conv_Leads l
        LEFT JOIN DASH_Conv_Sends j ON j.SubID = l.SubID
              AND j.EventDate > DATEADD(day, -30, l.CreatedDate)
              AND j.EventDate <= DATEADD(day, 126, l.CreatedDate)) x) u) v) w) y
    GROUP BY y.LeadId) z
LEFT JOIN _Open o ON o.JobID = z.OJob AND o.ListID = z.OList AND o.BatchID = z.OBatch AND o.SubscriberID = z.OSub AND o.IsUnique = 1 AND o.EventDate >= DATEADD(day, -31, DATEADD(month, DATEDIFF(month, 0, GETDATE()) - 3, 0))
LEFT JOIN _Click c ON c.JobID = z.OJob AND c.ListID = z.OList AND c.BatchID = z.OBatch AND c.SubscriberID = z.OSub AND c.IsUnique = 1 AND c.EventDate >= DATEADD(day, -31, DATEADD(month, DATEDIFF(month, 0, GETDATE()) - 3, 0))
LEFT JOIN _Job ojb ON ojb.JobID = z.OJob
LEFT JOIN _Job cjb ON cjb.JobID = z.CJob
