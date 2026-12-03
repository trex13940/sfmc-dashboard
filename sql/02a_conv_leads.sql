SELECT l.Id AS LeadId,
       l.Email AS Email,
       l.Status AS Status,
       l.CreatedDate AS CreatedDate,
       l.LastModifiedDate AS LastModifiedDate,
       l.Page_Origin__c AS PageOrigin,
       ISNULL(lm.ProductGroup, 'OTHER') AS LeadGroup,
       CASE WHEN sub.SubscriberID IS NULL THEN 0 ELSE 1 END AS SubFound,
       sub.SubscriberID AS SubID
FROM Lead_Salesforce_1 l
LEFT JOIN DASH_Product_Map lm ON lm.Source = 'LEAD' AND UPPER(l.Page_Origin__c) LIKE lm.Value
LEFT JOIN _Subscribers sub ON sub.EmailAddress = l.Email
WHERE l.CreatedDate >= DATEADD(month, DATEDIFF(month, 0, GETDATE()) - 3, 0) AND l.CreatedDate < DATEADD(day, 1, GETDATE())
  AND l.Email LIKE '_%@_%._%' AND l.Email NOT LIKE '% %' AND l.Email NOT LIKE '%@%@%' AND l.Email NOT LIKE '%..%' AND l.Email NOT LIKE '%@.%' AND l.Email NOT LIKE '%.@%' AND l.Email NOT LIKE '.%' AND l.Email NOT LIKE '%.' AND l.Email NOT LIKE '%@belfius.be' AND l.Email NOT LIKE '%@belins.be' AND l.Email NOT LIKE '%@belfiusdirect.be' AND l.Email NOT LIKE '%@coronadirect.be' AND l.Email NOT LIKE '%@%.belfius.be' AND l.Email NOT LIKE '%@%.belins.be' AND l.Email NOT LIKE '%@%.belfiusdirect.be' AND l.Email NOT LIKE '%@%.coronadirect.be'
