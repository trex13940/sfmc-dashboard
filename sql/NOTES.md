# Notes sur les requêtes SQL

Les fichiers `.sql` ne contiennent volontairement **aucun commentaire** : Automation Studio refuse parfois (`Incorrect syntax near the keyword SELECT`) les requêtes avec commentaires, et signale les apostrophes dans les commentaires. Les explications sont ici.

## quotidien/Q01_journey_kpi_monthly.sql
```
Cible : DASH_Journey_KPI_Monthly  | Mode : Update (upsert)  | PK : JourneyName + Month
   Rafraîchit le mois courant + le mois précédent (les Data Views ne gardent que ~6 mois :
   l historique plus ancien reste dans la DE, jamais écrasé).
   Attribution par mois d ENVOI (cohorte) : opens/clicks/etc. sont rattachés au mois du send.
   Seuls les événements IsUnique=1 sont joints -> pas de multiplication de lignes.
   FUSEAU : EventDate / GETDATE() sont en CST fixe (UTC-6, sans DST). Ils sont convertis en CET/CEST
   (Europe/Brussels, DST inclus) via TODATETIMEOFFSET + AT TIME ZONE ; les mois sont donc ceux de Belgique.
```
```
ObjectID seul : ActivityExternalKey = TriggeredSendCustomerKey ne correspond pas chez nous
```
```
pré-filtre large (CST)
```
```
mois précédent, en CET
```
```
MKT_ ou Oxx_
```

## Fichiers et ordre d'exécution
Voir le README (section « Automation Studio : classement et ordre des requêtes ») pour les tableaux complets. Résumé : `quotidien/Q01` à `Q15` (automation quotidienne, dans l'ordre), `backfill/B01` à `B10` (une seule fois), `audit/A01` à `A05` (à la demande), `diagnostic/D01` à `D03` (Query Studio), `archive/` (anciennes requêtes de conversions en une seule requête).

### Correspondance anciens numéros → nouveaux fichiers
Cette documentation et d'anciens messages parlent encore de « la requête 28 », « la 04 », etc. :

| Ancien | Nouveau | Ancien | Nouveau |
|---|---|---|---|
| 01 | `quotidien/Q01_journey_kpi_monthly` | 03 | `backfill/B01_journey_kpi` |
| 27 | `quotidien/Q02_journey_map` | 07 | `backfill/B02_email_kpi` |
| 28 | `quotidien/Q03_journey_kpi_daily` | 09 | `backfill/B03_link_clicks` |
| 06 | `quotidien/Q04_email_kpi_monthly` | 11 | `backfill/B04_domain` |
| 08 | `quotidien/Q05_link_clicks_monthly` | 14 | `backfill/B05_sms` |
| 10 | `quotidien/Q06_domain_monthly` | 16 | `backfill/B06_sub_monthly` |
| 13 | `quotidien/Q07_sms_monthly` | 25 | `backfill/B07_publist_monthly` |
| 15 | `quotidien/Q08_sub_monthly` | 04a / 04b / 04c | `backfill/B08` / `B09` / `B10` (conv_leads, conv_sends, conv_attribution) |
| 17 | `quotidien/Q09_audience_dist` | 20 | `audit/A01_audit_months` |
| 18 | `quotidien/Q10_audience_geo` | 19 | `audit/A02_audit_leads` |
| 23 | `quotidien/Q11_publist_snapshot` | 21 | `audit/A03_audit_summary` |
| 24 | `quotidien/Q12_publist_monthly` | 22 | `audit/A04_audit_signed` |
| 02a / 02b / 02c | `quotidien/Q13` / `Q14` / `Q15` (conv_leads, conv_sends, conv_attribution) | 30 | `audit/A05_audit_click_origin` |
| 02 | `archive/02_conversions_requete_unique` (remplacée par Q13 à Q15) | 00 / 12 / 26 | `diagnostic/D01` / `D02` / `D03` |
| 04 | `archive/04_backfill_conversions_requete_unique` (remplacée par B08 à B10) | 05 | n'a jamais existé |

Tous les fichiers des automations sont **sans commentaire** (Automation Studio les refuse parfois).

## Dates des backfills (B01 à B10)
Dates en CST (heure des Data Views), au format `AAAAMMJJ hh:mm:ss`. Par défaut du **01/07/2026 00:00 CEST (= 30/06/2026 16:00 CST) jusqu'au jour de lancement de l'automation inclus** : la borne haute est `DATEADD(day, 1, GETDATE())` (demain à la même heure, heure des Data Views), donc tout ce qui existe jusqu'à maintenant est pris, sans date de fin à mettre à jour. Juin est retiré (ses envois sortent des Data Views). Au prochain semestre, remplacer seulement la date de début (`20261231 17:00:00`). Pour découper par mois (timeout), remplacer la borne haute par la date de fin du mois (tableau ci-dessous). En cas de timeout (30 min), lancer plusieurs fois en changeant les deux dates du `WHERE s.EventDate` (envois) :

| Mois belge | >= | < |
|---|---|---|
| Juillet | 20260630 16:00:00 | 20260731 16:00:00 |
| Août | 20260731 16:00:00 | 20260831 16:00:00 |
| Septembre | 20260831 16:00:00 | 20260930 16:00:00 |
| Octobre | 20260930 16:00:00 | 20261031 17:00:00 |
| Novembre | 20261031 17:00:00 | 20261130 17:00:00 |
| Décembre | 20261130 17:00:00 | 20261231 17:00:00 |

Pour 04 (conversions), découper par date de création du lead : changer `CreatedDate >= ... AND CreatedDate < ...` avec les mêmes bornes, et l'envoi minimum `s.EventDate >= ...` = borne basse moins ~31 jours (par défaut `20260530 00:00:00`, repris aussi dans les jointures `_Open` / `_Click`).

## Liens (08 et 09)
- Un lien sans nom (`LinkName` vide) dont l URL contient `view.belfiusdirect.be` est renommé **ReadOnline**.
- Quand `LinkContent` (ou `LinkName`) est une URL (`http…`), tout ce qui suit `?` ou `#` est supprimé : les liens qui ne diffèrent que par leurs paramètres sont regroupés (moins de lignes dans la DE). Le texte qui n est pas une URL reste inchangé. La page applique la même règle à l affichage, y compris sur les données déjà chargées.
- La clé `RowKey` contient le nom du lien : si vous relancez le backfill après un de ces changements (renommage ReadOnline ou suppression des paramètres), utilisez le mode **Overwrite** sur `DASH_Link_Monthly` (une seule fois) pour ne pas garder les anciennes lignes à nom vide ; les passages quotidiens restent en **Update**.
- L API charge les liens **une journey et une période à la fois** (`&part=links&j=<journey>&from=yyyy-mm&to=yyyy-mm`), mois par mois avec `LookupRows` (rapide), les mois les plus récents d abord, avec un budget de 20 s : au-delà, la page affiche un résultat partiel et le dit, plutôt qu une erreur 408.
- Si le DE contient beaucoup de lignes, **recréez `DASH_Link_Monthly` avec une clé primaire composée dans cet ordre : `JourneyName`, `Month`, `RowKey`** (les autres champs inchangés). Les champs de clé sont indexés : filtrer sur `JourneyName` et `Month` devient quasi instantané. Rechargez ensuite avec le backfill `09` (Overwrite).
- Réglages dans la DE `DASH_Config` : `link_de_name` (nom de la DE, pour `LookupRows`), `link_de_key` (Customer Key, pour le repli) et `link_budget_ms`.

## Conversions : règles métier (02 et 04)
Approche « leads d'abord » : la requête part de **tous les leads valides** de `Lead_Salesforce_1` créés dans la période (tous statuts, adresse email valide et hors domaines de test : les leads sans email ou invalides sont exclus) et les compare aux emails reçus. `DASH_Conversions` a donc **une ligne par lead**.
- Journeys comparées : MKT_XSELL_, MKT_PROMO_, MKT_NEWS_, OCX_XSELL_ (emails marketing, le lead vient après) et OCL_, ODO_, ODD_OFF_ (emails déclenchés par le lead, ils partent après sa création). Fenêtre d'origine : 30 jours avant la création (marketing) ou 30 jours après (déclenché) (un email déclenché jusqu'à 1 h avant la création est toléré, pour les décalages d'horloge).
- Produit : l'email doit avoir un groupe de produit commun avec le lead (mapping `DASH_Product_Map`, voir plus bas) ou être de produit ALL.
- **Origine du lead** (`OriginKind`, journey = `JourneyName`) : `M` = généré après un email marketing (le dernier reçu avant la création) ; sinon `T` = a déclenché un email opérationnel (le premier email OCL / ODO / ODD_OFF dans les 30 jours après la création) ; sinon `N` = aucun email trouvé, la journey est « (no email) » (adresse absente de `_Subscribers`, ou aucun email correspondant).
- **Conversion** : un lead `Signed` (`IsConverted = 1`) est crédité au **dernier email reçu** parmi les emails ci-dessus : `ConvJourney`, `ConvEmailName`, `ConvSendMonth`. Règles de durée : un lead est valide **70 jours** après sa création ; une offre (ODD_OFF) peut être signée jusqu'à **8 semaines (56 jours) après le premier email d'offre** (premier ODD_OFF de produit compatible reçu dans les 70 jours). La signature est donc possible jusqu'à la plus tardive des deux dates (création + 70 jours, premier email d'offre + 56 jours). La date de signature est approchée par `Lead_Salesforce_1.LastModifiedDate` : sont retenus les emails reçus de 30 jours avant la création jusqu'à `LastModifiedDate`, ou jusqu'à la fin de validité ci-dessus si `LastModifiedDate` la dépasse ou n'est pas postérieure à la création. Pour la conversion, les emails marketing reçus après la création comptent aussi (contrairement à l'origine du lead). Un lead Signed sans email est crédité à « (no email) ». Limite : un lead modifié après sa signature pour une autre raison fait reculer l'estimation de la date de signature (dans la limite de la validité).
- Autres colonnes : `DaysToLead` = nombre de jours entre l'email d'origine et la création du lead (dans un sens ou l'autre), `Opened` / `Clicked` = ouverture / clic uniques sur l'email d'origine, `Product` = produit de la journey d'origine, `LeadProduct` = groupe de produit du lead, `EmailName` = email d'origine.
- Les statuts ne servent plus de filtre : tous les statuts sont comptés (le dashboard affiche les 8 plus fréquents en colonnes).
- **Produits : mapping dans la DE `DASH_Product_Map`** (colonnes `Source`, `Value`, `ProductGroup`, clé primaire sur les trois), modifiable depuis l'onglet « Product mapping » de la page d'administration. `Source` = `LEAD` (valeur ou motif `%` appliqué à `Page_Origin__c`, ex. `%UKP%`), `EMAIL` (motif appliqué à `PRODUIT|NOMDELAJOURNEY` en majuscules ; le motif le plus long l'emporte, ex. `HOM|%OWNER%` l'emporte sur `HOM|%`) ou `CONTRACT` (valeur de `Product2__c`, utilisée par la requête 22).
- Un lead dont `Page_Origin__c` n'est pas mappé reçoit le groupe `OTHER` (il ne correspond alors qu'aux journeys ALL). **Si `DASH_Product_Map` est vide, seules les journeys ALL reçoivent des leads** : cliquez sur « Add the default mapping » dans la page d'administration avant de lancer 02 / 04. Les valeurs par défaut reproduisent les anciennes règles codées en dur et ajoutent REN = RENTERS.
- Dans une requête SQL, le nom de la DE (et non sa Customer Key) est utilisé : la DE doit s'appeler `DASH_Product_Map`.
- **Migration** : ajoutez à `DASH_Conversions` les champs `OriginKind` Text(1), `ConvJourney` Text(200), `ConvEmailName` Text(200) et `ConvSendMonth` Text(7), puis relancez les backfills de conversions `backfill/B08` à `B10` une fois (par mois si le délai de 30 minutes est atteint). Tant que ces champs n'existent pas, le dashboard fonctionne comme avant et le signale.

## Audit de l'attribution des leads (19 à 22)
Pour valider la logique et comprendre pourquoi des leads manquent. Aucune de ces requêtes n'alimente le dashboard.
- **20** `DASH_Audit_Months` (clé Metric + Month, Overwrite) : par mois, nombre de leads créés, de leads avec email et statut suivi, de leads dont l'email est dans `_Subscribers`, d'envois dans `_Sent`, et de lignes dans `DASH_Conversions`. À lancer en premier : elle montre où la chaîne perd les leads (ex. aucun lead avant novembre dans `Lead_Salesforce_1`, ou aucun envoi avant une certaine date).
- **19** `DASH_Audit_Leads` (clé LeadId, Overwrite ; champs Text sauf SendsCandidate / SendsProductOk / SendsValid en Number) : une ligne par lead créé dans la fenêtre de dates (en tête du fichier, par défaut septembre 2026 ; une période d'un mois à la fois pour rester sous 30 minutes). `Reason` : 1 pas d'adresse email ou absente de `_Subscribers`, 2 aucun email d'une journey suivie autour de la création (de 30 jours avant à 126 jours après), 3 emails trouvés mais produit incompatible, 4 emails trouvés mais hors des règles de temps (marketing après le lead, déclenché avant lui), 8 généré après un email marketing, 9 a déclenché un email opérationnel. `SendsCandidate`, `SendsProductOk`, `SendsValid` montrent combien de candidats restent à chaque étape ; `Origin*` et `Conv*` = ce que la requête 04 attribue (mêmes règles, même mapping).
- **21** `DASH_Audit_Summary` (clé Month + Reason) : nombre de leads par mois et par raison, à partir de `DASH_Audit_Leads`.
- **22** `DASH_Audit_Signed` (clé LeadId, Overwrite) : pour les leads Signed de `DASH_Conversions`, nombre de contrats Active / Future du même email (`Contact_Salesforce_1.Email` = email du lead ; hypothèse à vérifier) et nombre dont `Product2__c` (mappé en groupe via les lignes `CONTRACT`) correspond au produit du lead.
- Les compteurs peuvent compter plusieurs fois un même envoi quand un produit appartient à plusieurs groupes (VEH = CAR et MOT).

## Colonnes et hypothèses à vérifier avec diagnostic/D02_probes.sql
- `_Sent.Domain` (insights domaines), `_Job.EmailName` (activités), `_Click.LinkName` / `LinkContent` (liens), `HASHBYTES` (clé de DASH_Link_Monthly).

## SMS (13 et 14)
Basées sur votre requête de reporting (quarterly) et adaptées au rythme mensuel :
- Source : `_SMSMessageTracking`. Un SMS long est stocké en plusieurs lignes (une par partie, colonne `Ordinal`) : le message est reconstitué avec `STRING_AGG(MessageText) WITHIN GROUP (ORDER BY Ordinal)`, puis **SMSCount = CEILING(longueur / 153)** (segments d un SMS concaténé).
- Un message = un abonné (`SubscriberKey`) + une activité (`JBActivityID`) + une date de création (`CreateDateTime`), comme dans votre requête.
- Activité : `JBActivityID = _JourneyActivity.ActivityID` ; le nom de la journey vient de `_Journey` (version la plus récente de l activité, pour éviter les doublons entre versions). Asset = `ActivityName`.
- **Sent** = somme des segments ; **Messages** = nombre de messages ; **UniqueRecipients** = abonnés distincts par journey, mois et asset ; **Delivered** / **Bounced** = segments des messages `Delivered = 1` / `Undelivered = 1`. Tests exclus.
- Mois en CET (la date est supposée en CST). Journeys MKT_ et Oxx_ uniquement, donc OKM_ et ODD_DOC_ aujourd hui.
- Limites : 153 caractères par segment vaut pour l alphabet GSM ; avec des caractères hors GSM (certains accents, emojis) un segment ne contient que 67 caractères, donc le total est sous-estimé. Les destinataires uniques sont distincts par mois ; sur plusieurs mois le dashboard les additionne.

## Base abonnés et géographie (15 à 18)
- **15 / 16** : `DASH_Sub_Monthly` (clé : SubscriberKey + Month). Par abonné et par mois (CET) : `RecMkt` / `RecOps` = e-mails reçus (envoyés et non bounced) des journeys MKT_ / Oxx_, `OpenMkt` / `ClickMkt` = ouvertures / clics uniques sur les e-mails marketing. Mode Update : seuls le mois courant et le précédent sont recalculés, l'historique n'est jamais écrasé.
- **17** : `DASH_Audience_Dist` (clé : AsOf, Win, Contract, RecBucket, Seg). Abonnés actifs hors leads (`SubscriberKey NOT LIKE '00QP%'`), avec `Contract` = Yes si `Contract_Salesforce_1` contient une ligne `Contact__c` = SubscriberKey et `Status__c` IN ('Active','Future'), sinon No ; répartis par fenêtre (3, 6, 12 mois complets avant le mois courant), par tranche d'e-mails marketing reçus (0, 1-2, 3-5, 6-10, 11-20, 21+) et par segment : `Clicker` (au moins 1 clic), `Opener` (au moins 1 ouverture, pas de clic), `NoEngagement` (reçu, ni ouvert ni cliqué), `NotReached` (aucun e-mail marketing reçu). `Months` = nombre de mois d historique réellement disponibles dans la fenêtre. `AsOf` = mois courant : un instantané par mois est conservé.
- **18** : `DASH_Contact_Geo` (clé : PostalCode), mode **Overwrite**. Compte les contacts de `Contact_Salesforce_1` (hors leads `00QP%`) par code postal, avec `WithContract` = nombre de ceux ayant un contrat Active ou Future, (`MailingPostalCode`, préfixes B- et BE- retirés, accepté seulement s il compte exactement 4 chiffres entre 1000 et 9999 ; sinon `N/A`). C est une **simple indication de répartition** : pas de jointure avec `_Subscribers` ni avec les envois, pas de notion d engagement ni de fenêtre de temps. `AsOf` = date du calcul (CET). Le fichier garde le nom `quotidien/Q10_audience_geo.sql`.
- Si 17 dépasse le délai de 30 minutes sur une très grande base, me le dire pour passer à un calcul par lots (la requête 18 est légère : elle ne lit que les contacts).

## Page d'administration
Voir la section « Page d'administration » du README (page `html/cloudpage_admin.html`). La page écrit dans `DASH_IP_Allowlist` et `DASH_Config` (par WSProxy, avec repli sur `UpsertData` / `DeleteData` par nom de DE) et vérifie chaque écriture par relecture. Les champs lus sont `IPAddress` / `Description` et `ConfigKey` / `Value`.

## Listes de publication (23 à 26)
Source : les DE `List_Info` (« Information »), `List_Newsletter`, `List_Promo` et `List_Survey` (champs `Subscriber Key`, `Email Address` et `Status`, écrits `[Subscriber Key]`… dans les requêtes), plus `_Subscribers` pour « All Subscribers ». Chaque membre est compté une fois par liste ; les leads (`00QP…`) et valeurs vides sont exclus. Le statut est le champ `Status` de chaque DE de liste (vide = « Unknown », plusieurs lignes pour une même clé : `MAX(Status)`) ; un membre `Active` dont la clé est absente de `_Subscribers` est compté « Not a subscriber » (il ne peut pas recevoir d'email). Pour All Subscribers, le statut vient de `_Subscribers`. Hypothèse à confirmer : la valeur `Active` du champ Status des DE.
- **23** `DASH_PubList_Snapshot` (clé : AsOf, ListName, Status, Contract), mode Update : membres par liste, statut et contrat actif ou futur (Yes / No). Un instantané par mois (`AsOf`) est conservé ; le dashboard compare le dernier au précédent.
- **24** et **25** `DASH_PubList_Monthly` (clé : ListName, Month), mode Update : inscriptions (`DateJoined`) et désinscriptions (`DateUnsubscribed`) par mois en CET, **All Subscribers uniquement** (les DE de listes n'ont pas de dates connues). 24 recalcule les 3 derniers mois chaque jour ; 25 est le chargement initial depuis le 01/01/2025.
- **26** sondes : `SELECT TOP 5 *` sur les 4 DE (Query Studio) et comptage de lignes / clés distinctes et de la répartition des valeurs de Status (cible `DASH_Debug`).
- La requête 27 (comparaison avec une DE source) n'existe plus.
- Test : la logique des requêtes 23 et 25 a été vérifiée sur une base de test (DuckDB) contre un calcul indépendant ; elles n'ont pas encore tourné dans Marketing Cloud.

## Délivrabilité : références des fournisseurs
- Complaints : `_Complaint` n'est alimentée que par les boucles de retour des fournisseurs qui en envoient (Microsoft, Yahoo). À notre connaissance Gmail n'en envoie pas : le taux de spam de Gmail se lit dans Google Postmaster Tools. Repères : Google, taux de spam sous 0,1 % et jamais 0,3 % ; Yahoo, sous 0,3 %.
- Bounces : aucun fournisseur ne publie de seuil ; repère de l'industrie, moins de 2 % au total et nettement moins de 1 % de hard bounces. `HardBounces` = nombre de lignes `_Bounce` dont `BounceCategory` commence par « Hard » (requêtes 01, 03, 10, 11) ; la sonde P10 de `diagnostic/D02_probes.sql` liste les valeurs réelles.
- « Delivered » = accepté par le serveur destinataire (envois moins bounces), pas forcément en boîte de réception.


## Journey mapping (27)
- **27** `DASH_Journey_Map` (clé : JourneyName ; champ Alias Text(100) non alimenté par la requête), mode **Update** : liste les journeys dont le nom ne commence pas par `MKT` (les journeys Oxx) à partir de `DASH_Journey_KPI_Monthly` (à lancer après la requête 01). Update ajoute les nouvelles journeys sans toucher à l'Alias déjà saisi dans la page admin (onglet *Journey names*).
- Les journeys qui reçoivent le même alias sont regroupées dans le dashboard : l'alias remplace la partie « campagne » du nom (`OKM_SCE2_VEH_MileageScenario2_ongoing` + alias `MileageRenewal` donne `OKM_SCE2_VEH_MileageRenewal_ongoing`). Le regroupement est appliqué à la lecture (page dashboard), les DE ne sont pas réécrites.

## Highlights (28)
- **28** `DASH_Journey_KPI_Daily` (clé : JourneyName, SendDay), mode **Overwrite** : mêmes indicateurs que la requête 01 mais par jour d'envoi (CET), sur les 45 derniers jours complets (la journée en cours est exclue : une journée partielle fausserait les comparaisons). Les ouvertures, clics, désinscriptions et plaintes sont attribués au jour d'envoi (cohorte), comme dans la vue mensuelle. Journeys `MKT_` et `Oxx_` uniquement. Fenêtre en jours glissants : pas de backfill nécessaire. Chaque jointure sur les vues d'événements (_Bounce, _Open, _Click, _Unsubscribe, _Complaint) est aussi limitée aux 47 derniers jours (une ouverture ou un clic suit toujours l'envoi) : résultats identiques, lecture bien moindre (première version : ~18 min).
- Elle lit les mêmes Data Views que la requête 01 (`_Sent`, `_JourneyActivity`, `_Journey`, `_Bounce`, `_Open`, `_Click`, `_Unsubscribe`, `_Complaint`) sur une période plus courte : le temps d'exécution est inférieur. Non encore exécutée dans Marketing Cloud (syntaxe T-SQL vérifiée).

## Sender rating (solution SenderRating V3.0, DE WeeklyStats)
- Le dashboard **ne recalcule rien** : il lit la DE `WeeklyStats` de la solution SenderRating (clé externe `WeeklyStats`, réglage `sender_weekly_de`). Une ligne par semaine (la semaine se termine le samedi), environ 9 semaines. Les pourcentages sont déjà en % (0,12 = 0,12 %).
- Mesures de la solution : envois et bounces sur **tous** les envois du compte ; ouvertures, clics et désabonnements sur un échantillon aléatoire de 5 000 envois par jour (DE `RandomPopulation`) ; plaintes sur le domaine qui en a le plus sur 30 jours, Gmail exclu ; moyennes sur 60 jours ; fuseau par défaut : heure centrale américaine.
- Score : si la DE contient `WeeklyScore`, `SendScore`, `ComplaintScore`, `BounceScore`, `ClickScore`, `OpenScore`, `UnsubscribeScore` (écrits par la solution), ils sont affichés tels quels ; sinon un **score estimé** est calculé dans le dashboard avec les mêmes plafonds (volume 30, plaintes 30, bounces 20, clics 10, ouvertures 5, désabonnements 5) : plaintes 30 points sous 0,1 % jusqu'à 0 à 0,3 %, bounces 20 points sous 2 % jusqu'à 0 à 5 %, volume et engagement par rapport à la moyenne.
- `DailyStats`, `RandomPopulation` et `RandomPopulationCurrentDay` ne sont pas lues par le dashboard.

## Noms de journeys avec espace ou tabulation au début (correctif 30/11/2026)
- Constat : des journeys envoyés manquaient dans le dashboard (ex. `MKT_PROMO_ALL_BlackDealsRetargeting_112026`, 3 161 envois le 24/11). Leur nom commence par un caractère invisible (tabulation = code 9, ou espace = code 32) : `LIKE 'MKT[_]%'` ne les reconnaissait pas, donc toutes les requêtes les écartaient. Trouvés par : `SELECT DISTINCT JourneyName, UNICODE(LEFT(JourneyName,1)) FROM _Journey WHERE JourneyName LIKE '%MKT[_]%' AND JourneyName NOT LIKE 'MKT[_]%'`.
- Correction : toutes les requêtes (01 à 19 et 28) lisent maintenant `_Journey` à travers un nom nettoyé (tabulation, retour à la ligne et espace insécable remplacés par un espace, puis LTRIM / RTRIM). Les filtres, regroupements et clés utilisent le nom propre.
- À faire après avoir remplacé les requêtes dans Automation Studio : relancer les backfills pour récupérer l'historique manquant : 03 (KPI mensuels), 07 (emails), 09 (liens, en Overwrite), 11 (domaines), 14 (SMS), 04 (conversions) ; 16 (abonnés) si besoin. Les requêtes quotidiennes (01, 06, 08, 10, 13, 28) rattrapent seules les 2 à 3 derniers mois.
- À éviter : un nom de journey qui commence par un espace ou une tabulation (copier-coller). La correction le tolère, mais mieux vaut le renommer dans Journey Builder.

## Conversions (02 / 04) et audit (19) : optimisation (30/11/2026)
- Les envois (`_Sent`) ne sont plus lus que pour les abonnés qui sont des leads de la période (`s.SubscriberKey IN (... _Subscribers ... Lead_Salesforce_1 ...)`) : un envoi à un abonné qui n'est pas un lead ne pouvait de toute façon jamais être rattaché à un lead (jointure sur l'abonné). Résultats identiques, beaucoup moins de lignes à joindre, trier et fenêtrer.
- Les jointures sur `_Open` et `_Click` sont limitées aux événements postérieurs à la date de début des envois (une ouverture ou un clic suit toujours l'envoi).
- Pour relancer 04 par tranches (si le délai de 30 minutes est encore dépassé), changer ensemble les dates de la fenêtre des leads (`WHERE CreatedDate >= ... AND CreatedDate < ...`), la même fenêtre dans le filtre `ld.CreatedDate` du sous-select des envois, et `s.EventDate >= ...` (30 jours avant le début de la fenêtre des leads, laisser sans limite haute). Mode Update : les tranches s'ajoutent sans doublon (clé LeadId).

## Jointures sur SubscriberKey (01/12/2026)
- Toutes les requêtes sur les Data Views (`_Sent`, `_Open`, `_Click`, `_Bounce`, `_Unsubscribe`, `_Complaint`, `_Subscribers`) joignent et comptent maintenant sur `SubscriberKey` au lieu de `SubscriberID` (les comptages `COUNT(x.SubscriberKey)` donnent les mêmes résultats tant que la clé n'est jamais vide). Les jointures avec les leads passent par `_Subscribers.EmailAddress` puis `SubscriberKey`.
- Relancer les requêtes quotidiennes ; les backfills ne sont nécessaires que pour comparer avec l'ancienne version (totaux `Sends`, `Opens`, `UniqueClicks` identiques attendus).
- **Retour en arrière sur les backfills (01/12/2026)** : les requêtes de backfill (03, 04, 07, 09, 11, 16) sont revenues à `SubscriberID` (la jointure sur `SubscriberKey`, une chaîne, les ralentissait jusqu'au timeout de 30 minutes). Les requêtes quotidiennes (01, 02, 06, 08, 10, 15, 19, 28) restent sur `SubscriberKey` ; si l'une d'elles dépasse le délai, la remettre sur `SubscriberID`. Le nettoyage des noms de journeys et l'optimisation des envois de leads (04) sont conservés.
- **Nettoyage des noms sans table dérivée (01/12/2026)** : la jointure sur une table dérivée qui nettoyait `_Journey` semble avoir ralenti les requêtes (timeouts des backfills, dont un mois seul). Les requêtes 01, 03, 06 à 11, 15, 16 et 28 rejoignent de nouveau `_Journey` directement : le filtre porte sur la colonne brute (avec en plus les variantes « une espace » ou « une tabulation » avant `MKT_` / `Oxx_`), et le nom nettoyé n'est calculé que dans le SELECT / GROUP BY. Même résultat, plan d'exécution comme avant. Limite : un nom précédé de deux caractères invisibles ou plus ne serait pas reconnu (le renommer dans Journey Builder). Les requêtes 02, 04 et 19 gardent leur nettoyage (il porte sur la petite liste des journeys).

## Conversions (02, 04) et audit (19) : adresses valides et tests exclus (01/12/2026)
- **Noms de journeys** : même méthode que la requête 01 (filtre sur le nom brut, tolérant à une espace ou une tabulation en tête ; nom nettoyé seulement dans le résultat), à la place de la table dérivée.
- **Leads retenus** : seulement ceux dont l'adresse email est valide (un seul `@`, un point après l'`@`, pas d'espace, pas de `..`, ne commence ni ne finit par un point) et dont le domaine n'est pas `@belfius.be`, `@belins.be`, `@belfiusdirect.be` ni `@coronadirect.be` (adresses de test ; domaine exact après l'`@`). Les **sous-domaines** (par exemple `@xxx.belfius.be`) restent **éligibles** : ce sont des leads saisis par un agent bancaire pour un client. Le filtre est appliqué à la liste des leads et au sous-select des abonnés qui limite les envois lus.
- **Attention (mode Update)** : les leads de test déjà écrits dans `DASH_Conversions` y restent (la clé est LeadId, une ligne qui ne revient plus n'est jamais supprimée). Pour les retirer, lancer une fois la requête 04 en mode **Overwrite** sur toute la période voulue, puis revenir en Update.
- Le contrôle d'email est volontairement simple (pas de validation complète du format) ; les comptes de la requête 20 (leads créés) ne sont pas filtrés : l'écart avec `DASH_Conversions` inclut donc les tests et les adresses invalides.

## Audit : origine des leads avec les emails cliqués (30, étude du 01/12/2026)
- **But** : mesurer, sans toucher à `DASH_Conversions`, ce que changerait une attribution qui préfère les emails **cliqués** par le contact avant la création du lead. Compare l'origine actuelle (dernier email marketing envoyé avant le lead) avec une origine « clic d'abord » (même règles de temps et de produit, mais les emails cliqués passent avant les emails seulement envoyés).
- **Niveau de preuve d'un email candidat** (colonnes `OriginEvidence` / `ClickEvidence`) : **4** clic sur un lien `Funnel(Produit)` du produit du lead ; **3** clic sur un lien `PageProduit(Produit)` du produit du lead ; **2** clic sur des liens non reconnus (page d'accueil, ex. Black Deals : le produit ne peut pas être vérifié par le lien) ; **1** clics seulement sur des liens d'autres produits ; **0** aucun clic avant la création du lead.
- **Noms de liens** : lus dans les règles de la page d'administration (onglet Link names, lignes `linkmap_*` de `DASH_Config`), noms de la forme `Funnel(CAR)` et `PageProduit(CAR)`. Le produit entre parenthèses doit être le **groupe produit** du mapping (CAR, MOT, PET, RENTERS, OWNER, FAM, ASS, FUN...). L'adresse est comparée sans paramètres ; la règle au motif le plus long gagne.
- **Cible** `DASH_Audit_Clicks` (clé LeadId, Overwrite) : LeadId Text(50) PK, Month Text(7), Status Text(50), LeadGroup Text(50), OriginKind Text(10), OriginJourney Text(200), OriginEvidence Number, ClickJourney Text(200), ClickEvidence Number, MarketingCandidates Number, ClickedCandidates Number, Change Text(30). `Change` : `Same email` (l'origine ne change pas), `Other email` (un autre email passe en tête) ou `No origin`.
- **Lecture** : `SELECT [Month], Change, ClickEvidence, COUNT(*) AS Leads FROM DASH_Audit_Clicks GROUP BY [Month], Change, ClickEvidence`. À regarder : la part de leads dont l'origine actuelle a `OriginEvidence` = 0 (aucun clic), et le nombre de `Other email` (leads qui changeraient d'attribution).
- **Limites** : un mois de leads à la fois (dates en tête, comme la 19) ; les clics après la création du lead sont ignorés, mais les liens cliqués avant et après le même envoi sont regroupés (le premier clic fixe la date). Requête non exécutée à la rédaction : tester d'abord sur une semaine de leads.

## Conversions en trois requêtes (02a-c quotidienne, 04a-c backfill) — 02/12/2026
La requête unique 02 / 04 dépassait le délai de 30 minutes. Elle est découpée en trois activités à lancer **dans cet ordre** (une automation à trois étapes) :

| Étape | Fichiers | Rôle | DE cible | Mode |
|---|---|---|---|---|
| A | `quotidien/Q13_conv_leads.sql` / `backfill/B08_conv_leads.sql` | leads valides de la période (adresse valide, hors domaines de test), groupe produit, abonné correspondant | `DASH_Conv_Leads` | Overwrite |
| B | `quotidien/Q14_conv_sends.sql` / `backfill/B09_conv_sends.sql` | envois des journeys de ces abonnés (la partie qui lit `_Sent`) avec le produit de chaque journey | `DASH_Conv_Sends` | Overwrite |
| C | `quotidien/Q15_conv_attribution.sql` / `backfill/B10_conv_attribution.sql` | attribution (mêmes règles qu'avant), ouvert / cliqué, noms d'emails | `DASH_Conversions` | Update |

- **Structures** (créer les deux DE intermédiaires, sans clé primaire) :
  - `DASH_Conv_Leads` : LeadId Text(50), Status Text(100), CreatedDate Date, LastModifiedDate Date, LeadGroup Text(50), SubFound Number, SubID Decimal(18,0) (l'adresse email et la page d'origine ne sont plus copiées : inutiles à l'étape C, donnée personnelle en moins ; si les colonnes `Email` et `PageOrigin` existent déjà dans la DE, elles peuvent être supprimées) (peut être vide).
  - `DASH_Conv_Sends` : SubID Decimal(18,0), EventDate Date, JobID Number, ListID Number, BatchID Number, JourneyName Text(200), Prod Text(30), JGroup Text(30).
- **Pourquoi c'est plus rapide** : seule l'étape B lit les Data Views volumineuses (`_Sent`), et uniquement pour les abonnés qui sont des leads. L'étape C, qui porte les fonctions de fenêtrage (classements, sommes), ne lit plus que deux petites DE ; ses seules lectures de Data Views sont `_Open`, `_Click` et `_Job`, limitées aux événements de la période.
- **Mêmes résultats** que la requête unique : jointures et règles inchangées (le groupe produit du lead, le produit du journey, les fenêtres de -30 à +126 jours, le choix de l'email d'origine et de l'email de signature). Un lead dont le produit est dans plusieurs groupes a toujours une ligne par groupe dans `DASH_Conv_Leads`.
- **Dates (backfill 04)** : à changer dans les trois fichiers : fenêtre des leads dans A, début des envois dans B, même date de début dans les jointures `_Open` / `_Click` de C. Dans les fichiers 02 (quotidiens) tout est relatif à la date du jour.
- **Si l'étape B dépasse encore le délai** : la lancer en deux fois (première moitié de la période en Overwrite, seconde en **Append**, avec une borne haute `s.EventDate < ...` ajoutée).
- Les requêtes d'origine (`archive/02_conversions_requete_unique.sql` et `archive/04_backfill_conversions_requete_unique.sql`) sont conservées dans `archive/` en attendant la validation de Q13 à Q15 et B08 à B10 : **elles remplacent la requête unique, elles ne coexistent pas avec elle** (même DE cible `DASH_Conversions`, même calcul) ; à supprimer ensuite. Les audits A02 (ex-19) et A05 (ex-30) restent des requêtes uniques.

## Revue de l'agent sfmc-data (04/12/2026)
- **Corrigé** : `quotidien/Q12_publist_monthly.sql` ne recalculait pas correctement le mois M-2 (les 7 à 8 premières heures du mois belge manquaient, et le Update écrasait la bonne valeur) : même méthode que 01 (lecture à partir de M-3 puis filtre sur le mois belge) ; `backfill/B07_publist_monthly.sql` démarre à `20241231 17:00:00` (= 01/01/2025 00:00 en heure belge) ; **relancer 25 une fois** pour réparer les valeurs déjà écrasées. Longueurs des DE alignées dans le README (`DASH_Conversions.Product` Text(30), `LeadProduct` Text(50), `DASH_Audit_Leads.PageOrigin` Text(200)). `DASH_Conv_Leads` ne contient plus l'adresse email ni la page d'origine.
- **À vérifier dans Query Studio avant toute modification** (contrôles K1, K2, K5, K13, K14, K16, K21 du rapport complet : `docs/revue_sql_2026-12-04.md`) : sémantique de `IsUnique` pour `_Click` (risque de multiplication des lignes), préfixes de catégories acceptés par `O__[_]%`, journeys écartées du produit, signatures tardives au-delà de la fenêtre des quotidiennes (leads de 92 à 126 jours), comptage des segments SMS de 154 à 160 caractères, longueurs réelles des champs écrits dans `DASH_Conversions`.

## Requêtes quotidiennes : retour à SubscriberID (05/12/2026)
- La requête 01 (3 mois glissants) dépassait le délai de 30 minutes alors que son backfill 03 (six mois) passait. Les deux fichiers ne différaient que par les dates et par la jointure (`SubscriberKey` pour la 01, `SubscriberID` pour la 03) : la jointure sur la clé (texte) est la cause. Toutes les requêtes sur les Data Views (01, 02, 06, 08, 10, 15, 19, 28, 30) joignent de nouveau sur `SubscriberID` (nombre), comme les backfills. Dans la 15, la colonne de sortie `SubscriberKey`, le filtre `00QP%` et le regroupement restent sur la clé (c'est la clé de `DASH_Sub_Monthly`).
- Chaque requête quotidienne est maintenant identique à son backfill, aux dates près (vérifié par comparaison de fichiers).

