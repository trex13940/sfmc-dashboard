# Dashboard Journeys SFMC

Tableau de bord des KPI e-mail / SMS des journeys Salesforce Marketing Cloud, sous forme de CloudPage.

**Architecture** : Data Views → (Automation Studio, SQL) → Data Extensions agrégées → CloudPage API (SSJS, JSON) → CloudPage dashboard (HTML/JS). Les DE gardent l'historique au-delà des ~6 mois de rétention des Data Views.

```
html/         les 3 CloudPages à coller dans Marketing Cloud (cloudpage_api, cloudpage_dashboard, cloudpage_admin)
sql/          requêtes d'Automation Studio, classées par dossier : quotidien/ (Q01 à Q15), backfill/ (B01 à B10), audit/ (A01 à A05), diagnostic/ (D01 à D03), archive/ + NOTES.md (règles métier, correspondance des anciens numéros)
geo/, tools/  données et scripts de la carte de Belgique (voir « Carte »)
screenshots/  captures de chaque page, dans l'ordre d'affichage (données fictives)
```

---

## 1. Mises à jour à déployer et tester dans Marketing Cloud

Les demandes ci-dessous (faites à partir de 16 h le 27/11/2026) sont **implémentées et poussées, mais jamais exécutées dans Marketing Cloud** : elles ont été validées uniquement sur des données fictives (navigateurs Chromium et WebKit), des tests de logique SQL sur une base de test (DuckDB) et un contrôle de syntaxe T-SQL / JavaScript ES3. Les premiers essais réels peuvent donc révéler des écarts (noms de champs, performance, délais d'exécution).

### À faire maintenant (état au 04/12/2026)
Les étapes A, B et C plus bas restent la référence détaillée des changements plus anciens. Cette section ne garde que l'**état réel** après les essais dans Marketing Cloud et les revues de l'équipe d'agents (SQL : `docs/revue_sql_2026-12-04.md`, design : `docs/revue_design_2026-12-04.md`).

**Fait et confirmé**
- [x] **Sécurité** : clés régénérées, adresse IP temporaire retirée de `DASH_IP_Allowlist`.
- [x] **Rôles basic / medium / admin** : trois clés, droits par onglet (*Access management*), `admin_url` renseigné, droits vérifiés dans le dashboard ; engrenage admin sur la ligne des onglets.
- [x] **Data extensions et requêtes** : `DASH_Journey_KPI_Daily` et `DASH_Journey_Map` créées, requêtes 27 et 28 lancées.
- [x] **Sender rating**, **listes de publication** (statuts `Active` / `Unsubscribed`) : validés.
- [x] **Journeys dont le nom commence par une espace ou une tabulation** : retrouvés grâce à la correction des requêtes (le renommage n'est pas possible tant que le journey est actif).
- [x] **Backfills** (03, 07, 09, 11, 14, 16) sur le semestre en cours, six mois d'un coup, dans les 30 minutes. Date de fin = jour de lancement ; juin 2026 est exclu (envois sortis des Data Views, perte acceptée).
- [x] **Conversions** : le backfill en trois étapes (04a, 04b, 04c) passe ; leads de test retirés de `DASH_Conversions` ; filtre en place (adresse valide, domaines internes exclus ; les sous-domaines comme `@xxx.belfius.be` restent éligibles : leads saisis par un agent bancaire).
- [x] **Attribution des leads** : la logique actuelle est conservée (pas de développement web pour transmettre les UTM).

**À déployer (derniers changements poussés)**
- [ ] **Créer les DE `DASH_Campaigns` (clé primaire JourneyName) et `DASH_Campaign_Assets` (clé primaire AssetName)** (champs dans le tableau des data extensions) puis republier `cloudpage_admin.html` : onglet *Campaign names* (outil de nommage).
- [ ] **Republier `cloudpage_dashboard.html` et `cloudpage_admin.html`** (revue design : infobulles au format belge, mode sombre, notes repliables, admin lisible sur mobile, bouton Save à deux états). L'API et les DE ne changent pas.
- [ ] **Remplacer dans Automation Studio** les requêtes Q12, B07, Q13, Q15, B08 et B10 (voir les noms dans le tableau de la section 2) par les nouvelles versions, puis **relancer `B07_publist_monthly.sql` une fois** (répare les mois de janvier 2025 et les valeurs de M-2 déjà écrasées par l'ancienne 24).
- [ ] **Renommer les activités de requête dans Automation Studio** avec les nouveaux noms (Q01 à Q15, B01 à B10, A01 à A05 ; tableaux dans la section 2) pour que l'ordre alphabétique soit l'ordre de run, et **ne garder que Q13 à Q15 pour les conversions** : supprimer l'ancienne requête unique (`archive/02_conversions_requete_unique.sql`) de l'automation une fois Q13 à Q15 validées (la 04 d'origine, de même, une fois B08 à B10 faits).
- [ ] **`DASH_Conv_Leads`** : l'adresse email et la page d'origine ne sont plus copiées ; supprimer les colonnes `Email` et `PageOrigin` de la DE (facultatif, elles resteront vides).
- [ ] **Longueurs de champs** : `DASH_Conversions.Product` Text(30), `DASH_Conversions.LeadProduct` Text(50) et, si elle existe, `DASH_Audit_Leads.PageOrigin` Text(200) (évite « String or binary data would be truncated »).

**À tester**
- [ ] **Requêtes quotidiennes** (01, 06, 08, 10, 15, 28 et 02) : elles sont revenues sur `SubscriberID` (la 01 dépassait les 30 minutes avec `SubscriberKey`, son backfill passait) ; remplacer leur texte dans Automation Studio et vérifier la durée du prochain passage (la 01 devrait redevenir rapide).
- [ ] **Conversions quotidiennes en trois étapes** (`quotidien/Q13_conv_leads.sql`, `quotidien/Q14_conv_sends.sql`, `quotidien/Q15_conv_attribution.sql`, dans cet ordre, vers `DASH_Conv_Leads` et `DASH_Conv_Sends` en Overwrite puis `DASH_Conversions` en Update) : mettre dans l'automation quotidienne **à la place** de l'ancienne requête unique (`archive/02_conversions_requete_unique.sql`, à ne pas laisser tourner en même temps : même DE cible) et tester (durée, nombre de lignes comparé à la version unique).
- [ ] **Contrôles de cohérence de la revue SQL** (rapport `docs/revue_sql_2026-12-04.md`, section 5, à lancer un par un dans Query Studio) : **K2** (sémantique de `_Click.IsUnique` : risque de lignes multipliées dans les KPI), **K1**, **K5** (catégories acceptées par `O__[_]%`), **K13** (journeys écartées du produit), **K14** (signatures tardives, leads de 92 à 126 jours), **K16** (SMS de 154 à 160 caractères comptés pour 2 segments), **K21** (longueurs réelles des champs). Selon les résultats : correctifs proposés dans le rapport (A3, R1 à R5).

**À faire**
- [ ] **Journeys PROMO de l'été** : `PromoOffers_072026` (présence dans `DASH_Journey_KPI_Monthly` après le backfill de juillet, comparaison du nombre d'envois avec Intelligence Reports) ; `PromoLastChanceFR/NL_062026` (envoyés en juin : perte acceptée) ; chercher d'éventuels autres journeys PROMO absents.
- [ ] **Audit de l'attribution des leads** (requêtes 19 à 22) : lancer, examiner `DASH_Audit_Months`, `DASH_Audit_Summary`, `DASH_Audit_Signed`, signaler les cas qui paraissent faux ; confirmer l'hypothèse `Contact_Salesforce_1.Email` = email du lead.
- [ ] **Requête 20** (leads créés par mois) : décider si elle doit appliquer les mêmes filtres que les conversions (adresse valide, domaines internes exclus) pour que l'audit compare des chiffres équivalents.
- [ ] **Étude « emails cliqués »** (`sql/audit/A05_audit_click_origin.sql`, Query Studio 2) : nommer les liens des pages produits `PageProduit(Produit)` et vers le funnel `Funnel(Produit)` avec les **codes de groupe produit** (CAR, MOT, PET, RENTERS, OWNER, FAM, ASS, FUN...) ; lancer la requête sur une semaine de leads puis un mois ; donner les comptes par `Change` et `ClickEvidence` (part des leads sans clic, nombre de leads qui changeraient d'origine).
- [ ] **Au prochain semestre** : dans les backfills, remplacer seulement la date de début (`20261231 17:00:00`).
- [ ] **Facultatif** : supprimer l'ancienne clé `token` (page admin, *Settings* > *Access keys*) si elle existe encore ; vérifier `reco_gap_pt` (écart relatif en %, défaut 10) s'il avait été personnalisé ; donner un nom convivial aux journeys équivalentes (onglet *Journey names*) ; décider de la police de la marque (`Belfius21`, sous licence) et des recommandations de design non appliquées (R9, R11 à R17, R19 à R30 du rapport design).

### Étape A : fichiers à recoller (les 3 CloudPages, nouveaux chemins `html/`)
| Fichier | Contenu |
|---|---|
| `html/cloudpage_api.html` | API : lit les nouveaux champs de `DASH_Conversions` (repli automatique si absents) |
| `html/cloudpage_dashboard.html` | toutes les modifications du dashboard listées plus bas |
| `html/cloudpage_admin.html` | onglets *Link names* et *Product mapping*, boîtes de confirmation natives |

### Étape B : données et requêtes (dans cet ordre)
1. **Créer `DASH_Product_Map`** : `Source` Text(10), `Value` Text(100), `ProductGroup` Text(30), clé primaire sur les trois champs. Puis, dans la page d'administration, onglet *Product mapping* : bouton **« Add the default mapping »**. Sans mapping, seules les journeys au produit ALL reçoivent des leads.
2. **Ajouter à `DASH_Conversions`** (Text) : `OriginKind` (1), `ConvJourney` (200), `ConvEmailName` (200), `ConvSendMonth` (7).
3. **Vérifier que `Lead_Salesforce_1` contient le champ `LastModifiedDate`** (utilisé comme date de signature approchée).
4. **Lancer `sql/backfill/B08_conv_leads.sql`, `B09_conv_sends.sql` puis `B10_conv_attribution.sql`** (Run Once, dans l'ordre ; par mois si le délai de 30 minutes est dépassé), puis laisser tourner Q13, Q14 et Q15 dans l'automation quotidienne.
5. **Listes de publication** (nouvelle vue *Insights › Publication lists*, basée sur les DE `List_Info`, `List_Newsletter`, `List_Promo` et `List_Survey`) : créer `DASH_PubList_Snapshot` (**AsOf** Text(7), **ListName** Text(200), **Status** Text(20), **Contract** Text(3) en clé primaire ; Subscribers Number) et `DASH_PubList_Monthly` (**ListName** Text(200), **Month** Text(7) en clé primaire ; Joined, Unsubscribed Number, uniquement All Subscribers). Lancer d'abord `sql/diagnostic/D03_probe_lists.sql` (partie A dans Query Studio : `SELECT TOP 5 *` sur les 4 DE) (les champs des DE sont `Subscriber Key`, `Email Address` et `Status`, d'où les crochets dans les requêtes ; la partie B de la sonde donne les valeurs de Status). Puis `sql/backfill/B07_publist_monthly.sql` (une fois) et `sql/quotidien/Q11_publist_snapshot.sql` / `sql/quotidien/Q12_publist_monthly.sql` (quotidiennes, mode Update). Ajouter les deux requêtes à l'automation.
6. **Hard bounces** : ajouter le champ `HardBounces` (Number) à `DASH_Journey_KPI_Monthly` et à `DASH_Domain_Monthly`, lancer `sql/diagnostic/D02_probes.sql` (sonde P10) pour vérifier les valeurs de `BounceCategory` dans `_Bounce` (les requêtes comptent les catégories qui commencent par « Hard »), puis relancer **une fois** `sql/backfill/B01_journey_kpi.sql` et `sql/backfill/B04_domain.sql` (mode Update). Sans ce champ, le dashboard fonctionne comme avant et le signale.
7. Facultatif, pour contrôler l'attribution : `sql/audit/A01_audit_months.sql`, puis `sql/audit/A02_audit_leads.sql` (un mois à la fois), `A03` et `A04` (DE cibles décrites dans `sql/NOTES.md`).

### Étape C : ce qui a changé et ce qu'il faut tester
| # | Modification | À tester dans Marketing Cloud |
|---|---|---|
| 1 | **Page d'administration : erreur de publication** (« incomplete or incorrect MC scripting »). Le code serveur évite les séquences `/*`, `*/` et `%` dans les chaînes ; les messages d'erreur ont été reformulés. La cause exacte n'a pas pu être confirmée. | Republier `cloudpage_admin.html`. Si l'erreur revient : indiquer la page concernée ; repli possible sur la version d'avant les deux nouveaux onglets (commit `5568a65`). |
| 2 | **Admin : onglets *Link names* et *Product mapping*** (règles de noms de liens `linkmap_NNN` dans `DASH_Config`, mapping dans `DASH_Product_Map`). | Ajouter les règles `view.belfiusdirect.be` = ReadOnline et `belfiusdirect.be/*/contactus` = ContactUs ; ajouter / supprimer une ligne de mapping ; vérifier l'effet dans *Journey analysis*. |
| 3 | **Noms d'assets** : « Website » est retiré sans supprimer le `_` qui le précède (`CAR_WebsiteContinueLater` devient `CAR_ContinueLater`). | *Journey analysis* > By email : les noms ont leur langue (colonne Lang). |
| 4 | **Journey analysis : sélecteur de journey avec recherche**, aucune journey présélectionnée (page vide tant qu'aucune n'est choisie). Liens groupés par email, sans colonne Lang. | Ouvrir l'onglet directement : seul le message s'affiche ; taper quelques mots, choisir avec le clavier ; ouvrir une journey depuis l'onglet Journeys. |
| 5 | **Leads « leads d'abord »** : tous les leads sont comparés aux emails reçus (marketing avant le lead, opérationnels OCL / ODO / ODD_OFF après), conversions créditées au dernier email reçu avant `LastModifiedDate`, validité du lead 70 jours et offres ODD_OFF signables 8 semaines après le premier email d'offre. | Onglet *Conversions* : cartes (leads, signés, taux, après un email marketing, déclenchés, sans email), ligne « (no email) », colonnes « Signed (these leads) » et « Conversions credited ». Comparer avec les résultats de `audit/A02_audit_leads.sql`. Vérifier le nombre de leads d'avant novembre. |
| 6 | **Colonnes Type et Product** : libellé seul (le code est dans l'infobulle). | Définir quelques libellés (onglet *Friendly labels*) et vérifier les tableaux. |
| 7 | **Insights** : les boutons Deliverability / Subscriber base / Geography sont toujours tout en haut. | Parcourir les trois vues. |
| 8 | **Geography** : correction des bulles trop grandes en vue « % with contract » (codes postaux), couleur relative à la moyenne, valeur écrite sur chaque province. | Vue Provinces seule (la vue Postal codes a été retirée, voir ligne 20). |
| 9 | **Bonnes pratiques web** : confirmations de la page admin dans une boîte de dialogue native, ombre de défilement des tableaux en CSS pur, thèmes clair / sombre déclarés, zones de tableau accessibles au clavier, annonce du tri. | Supprimer une ligne dans la page admin (Échap annule) ; tableaux larges (ombre à droite, Tab puis flèches) ; thème sombre. |
| 10 | **Revue de design** : ligne de contexte sous les filtres (période et filtres appliqués), valeurs des cartes en couleur neutre, 4 cartes KPI principales et les autres en bandeau discret, Deliverability en grille 2 × 2, **tableaux en mode « ratios » par défaut** (bouton « All columns » pour les volumes). | Vérifier la ligne de contexte sur chaque onglet ; les liens enregistrés avant cette version ouvrent le mode ratios. |
| 11 | **Sélecteur de période** : une seule liste remplace *From / To* (voir la liste ci-dessous). La période choisie est dans l'adresse (`per=`). | Essayer chaque période ; elle est calculée sur la date de « Data as of » (heure belge). Les anciens liens avec `from=` / `to=` sont ignorés (retour à « All periods »). |
| 12 | **Journey analysis : comparaison de deux journeys** (liste « Compare with »). Tableau de 9 indicateurs côte à côte avec la différence, graphique d'engagement, détail de la journey A en dessous ; la comparaison est dans l'adresse (`j2=`). | Comparer deux journeys (ex. Newsletter Q2 et Q3) sur une période ; vérifier les totaux avec l'onglet Journeys. |
| 13 | **Insights › Publication lists** : membres actifs de chaque liste (DE `List_Info`, `List_Newsletter`, `List_Promo`, `List_Survey`) avec ou sans contrat, désinscrits, bounced / held, évolution par rapport à l'instantané du mois précédent ; inscriptions / désinscriptions par mois pour All Subscribers. Nouvelles DE et requêtes 23 à 26 (étape B, point 5). | Voir la section « Listes de publication : à confirmer » ci-dessous. |
| 14 | **Recommandations** : nouvel onglet *Recommendations* (entre Insights et Alerts). 13 contrôles calculés sur les données déjà chargées : bounce par journey et par domaine, plaintes, baisse du taux de livraison, ouverture et clic sous la médiane des journeys semblables, baisse par rapport à la période précédente, écart FR / NL, emails faibles dans une journey, leads qui ne signent pas, leads sans email, comparaison des origines, abonnés avec contrat non joints, fatigue selon la fréquence, listes qui perdent des abonnés, provinces sous-couvertes. Seuils réglables dans la page admin (*Settings* : `reco_min_sends`, `reco_min_leads`, `reco_gap_pt`). | Vérifier que les constats sont cohérents avec ce que vous connaissez des journeys, ajuster les seuils, regarder la liste « Checks not run » (données manquantes) et le détail via « See the data ». |
| 15 | **Délivrabilité alignée sur Google, Yahoo et Microsoft** : plaintes à deux niveaux (« Watch » dès 0,1 %, « Fix » dès 0,3 %, repères de Google et Yahoo), bounces séparés en hard et soft (« Watch » dès 1 % de hard bounces, « Fix » dès 2 %), rappel que Gmail ne remonte pas ses plaintes (Postmaster Tools), tableau « chiffres contre références » et encadré des exigences (SPF / DKIM / DMARC, désinscription en un clic) dans *Insights › Deliverability*, ouvertures jugées avec prudence (protection de la vie privée) : un écart d'ouverture n'est « Fix » que si les clics le confirment. | Exécuter la sonde P10 ; vérifier que `HardBounces` se remplit ; comparer la ligne « Complaint rate » avec Google Postmaster Tools. |
| 16 | **Erreur « The request has taken longer than the maximum time allowed » (408)** : l'API ne renvoie plus tout en une requête. `cloudpage_api.html` : le chargement initial ne contient que les KPI des journeys ; leads, emails et domaines sont lus par des requêtes séparées (`part=conv`, `email`, `domain`), chacune avec sa propre limite de temps ; les leads (`DASH_Conversions`, trop volumineuse pour une seule requête : 408 constaté en test) sont lus **un mois d'envoi par requête** (`&m=aaaa-mm`, 12 mois avant la première journey jusqu'au mois courant) ; un mois encore trop volumineux (novembre 2026 en test) est relu **jour par jour** (`&d=aaaa-mm-jj`). **Republier `cloudpage_api.html` et `cloudpage_dashboard.html` ensemble.** | Republier les deux pages. |
| 17 | **Revue design et tendances UI/UX (appliquée)** : graphiques mensuels sans double axe (Volumes / Open rate / Clics et bounces), mini-courbes de tendance (6 mois) dans les cartes, leads par mois en échelle logarithmique, Top 5 domaines et journeys avec barres de **taux** et repères de seuil (1 % / 2 % rebonds, 0,1 % / 0,3 % plaintes), carte en 5 classes de quantiles, liste de publication en barres tant qu'il n'y a qu'un instantané ; bandeau d'avertissement en pastille repliée, recommandations groupées par gravité (Insights repliés) sur 2 colonnes, menu **View** (colonnes, Expand / Collapse), panneau **Filters** replié sur mobile, titre « Marketing journeys dashboard », période / onglet / colonnes mémorisés entre deux visites (localStorage) ; admin : recherche, sélection multiple et suppression groupée des IP, bouton de suppression discret. Corrections trouvées sur les pages réelles : statuts `_Subscribers` en minuscules, 429 (réessais), étiquettes de l'axe vertical. | Republier `cloudpage_dashboard.html` et `cloudpage_admin.html`. |
| 18 | **Journey mapping (regrouper les journeys équivalentes)** : nouvelle DE `DASH_Journey_Map` (**JourneyName** Text(200) clé primaire, **Alias** Text(100)), alimentée par `sql/quotidien/Q02_journey_map.sql` (Update, après la requête 01, uniquement les journeys Oxx ; l'Alias saisi n'est jamais écrasé). Nouvel onglet **Journey names** dans la page admin : un nom convivial par journey (ou le même pour une sélection). Les journeys qui reçoivent le **même nom** sont regroupées dans le dashboard (le nom de campagne est remplacé ; famille, type, produit et période restent ceux de la journey). Le regroupement est appliqué à la lecture : pas de backfill. Nouvelles réglages `journey_map_de` / `journey_map_name` (facultatifs). | Créer la DE, lancer la requête 27, republier les deux pages. |
| 19 | **Nouvel onglet Highlights (premier onglet, ouvert par défaut)** : chiffres clés des **30 derniers jours** comparés aux 30 jours précédents (Sends, Delivery, Open, CTR, Bounce, Unsub, Complaint, mini-courbes journalières), campagnes **MKT** envoyées sur la période avec un statut simple (OK / Watch / Fix / peu d'envois) comparé aux campagnes similaires, et « Needs attention » : 3 alertes de volume et 3 recommandations les plus importantes. Nouvelle DE `DASH_Journey_KPI_Daily` (une ligne par journey et par jour, ~45 jours, écrasée chaque nuit) et nouvelle requête `sql/quotidien/Q03_journey_kpi_daily.sql`. L'API ajoute `part=daily`. | Créer la DE, ajouter la requête 28 à l'automation (**Overwrite**), la lancer une fois, republier `cloudpage_api.html` et `cloudpage_dashboard.html`. |
| 20 | **Retrait de la vue par codes postaux et des « pt »** : Insights › Geography n'affiche plus que les provinces (carte en 5 classes). Toutes les comparaisons sont exprimées en **%** (variation relative) : flèches des cartes, recommandations (« open rate 12 % below similar journeys ») et statuts de Highlights ; plus aucun « pt ». Le réglage `reco_gap_pt` devient un **écart relatif en %** (défaut 10 au lieu de 5 points). | Republier `cloudpage_dashboard.html` et `cloudpage_admin.html`. Si `reco_gap_pt` avait été personnalisé, revoir sa valeur. |
| 21 | **Page blanche sur Safari (iPhone)** : le code fonctionne dans WebKit (moteur commun à Safari et à Firefox sur iOS) ; **cause confirmée** : le réglage Safari « Masquer l'adresse IP » (iCloud Private Relay) sur « Traqueurs et sites web » donne à Marketing Cloud une IP Apple qui n'est pas dans `DASH_IP_Allowlist`. Solution : régler « Masquer l'adresse IP » sur **Traqueurs uniquement** (ou Désactivé) pour ce site ; les IP du relais ne sont pas stables, on ne les met pas dans la liste. Ajout d'un **filet de sécurité** : si une erreur de script empêche le démarrage, la page affiche le message d'erreur et le navigateur au lieu d'une page blanche. | Republier `cloudpage_dashboard.html`, rouvrir la page sur Safari et noter le message affiché s'il y en a un. |
| 22 | **Sender rating (Insights, carte Highlights, recommandations)** : reprend les données de la solution SenderRating déjà installée (DE `WeeklyStats`, aucune requête ni DE de plus). Vue **Insights › Sender rating** : score /100 et ses 6 composantes (volume 30, plaintes 30, bounces 20, clics 10, ouvertures 5, désabonnements 5) tels que stockés par la solution (score estimé avec les mêmes plafonds si la DE n'a pas les champs de score), plaintes et bounces avec repères 0,1 % / 0,3 % et 2 % / 5 %, catégories de bounces, ouvertures / clics / désabonnements, volumes, tableau des 9 semaines. Carte « Sender score » sur Highlights (cliquable) et 3 règles dans Recommendations (plaintes, bounces, baisse du score). Nouvelle partie `part=sender` de l'API et réglage `sender_weekly_de` (défaut `WeeklyStats`). Sans le code externe de la solution (hébergé sur un site tiers). | Republier l'API et le dashboard ; passer l'automation `SenderRating` à **une exécution par jour** (voir le bloc « À faire maintenant »). |
| 23 | **Optimisation du chargement et du code (revue web design / développement)** : **période par défaut = trimestre en cours** (non mémorisée entre deux visites) ; les **leads ne sont lus que pour les mois de la période** choisie (du plus récent au plus ancien, deux requêtes à la fois) puis, si la période s'élargit, seulement les mois manquants ; les parties légères (daily, email, domain, Sender rating) partent **en parallèle** de la première requête ; réponses légères gardées 10 minutes en cache de session (ajouter `?nocache` à l'adresse pour l'ignorer) ; le regroupement des journeys (`DASH_Journey_Map`) voyage avec la première réponse de l'API au lieu d'être lu pendant la construction de la page ; Chart.js ne bloque plus l'affichage (script différé) ; les arrivées tardives de données sont regroupées en un seul affichage ; recommandations et alertes mémorisées ; animations de graphiques supprimées ; comparaison des journeys semblables sans double boucle ; suppression du code mort (CSS et fonction non utilisés). **Admin** : les actions ne relisent plus que ce qui a changé (4 lectures de DE au lieu de 8 ou 9 par action) et ne réaffichent que le panneau concerné. **API** : lecture en une seule passe (conversion des nombres pendant la lecture) et recherche d'IP arrêtée à la première correspondance. | Republier `cloudpage_api.html`, `cloudpage_dashboard.html` et `cloudpage_admin.html` **ensemble**. |
| 24 | **Journeys manquants (nom avec tabulation / espace au début)** : certains journeys (ex. `MKT_PROMO_ALL_BlackDealsRetargeting_112026`) commencent par un caractère invisible et étaient écartés par le filtre `MKT[_]%` de toutes les requêtes. Les requêtes 01 à 19 et 28 nettoient maintenant le nom du journey (tabulation, espace, espace insécable). **À faire** : remplacer les requêtes dans Automation Studio et relancer les backfills 03, 07, 09, 11, 14 et 04 (voir `sql/NOTES.md`). |
| 25 | **Rôles basic / medium / admin et droits par onglet** : trois clés (`basic_token`, `medium_token` — remplace `token`, lu comme medium tant qu'il existe — et `admin_token`) ; section *Access management* de la page d'administration (case par onglet et par rôle, admin tout coché par défaut, héritage basic ⊆ medium ⊆ admin) ; droits appliqués par l'API (parties de données refusées hors droits) ; bouton *Admin* dans le dashboard pour l'admin (`admin_url`). **À faire** : republier les trois pages ensemble, créer `medium_token` (et `basic_token`), renseigner `admin_url`, régler les droits. |
| 26 | **Revue design (agent sfmc-ux-ui) et application des 10 premiers changements (agent sfmc-cloudpage-front)** : infobulles des graphiques au format belge et en %, carte de graphique vide masquée (Conversions), en-tête aligné sur le contenu, lignes enfants distinctes de la ligne TOTAL, mode sombre corrigé (séries et sparklines), survol limité aux cartes cliquables, légendes et barres, notes de bas de page repliables (ouvertes automatiquement quand elles portent un avertissement), page admin lisible sur mobile et bouton Save à deux états (rouge quand la valeur est modifiée). Le rapport complet (30 recommandations R1 à R30) est dans `docs/revue_design_2026-12-04.md` ; R9, R11 à R17 et R19 à R30 ne sont pas appliquées. **À faire** : republier `cloudpage_dashboard.html` et `cloudpage_admin.html`. |
| 27 | **Outil de nommage intégré (onglet *Campaign names* de la page admin)** : remplace le fichier HTML de nommage. On choisit le flux, le type de communication, le **produit de la campagne** (un seul code : ALL, une catégorie HOM / PET / VEH ou un produit), le nom de campagne et le mois ; pour ALL et les catégories on coche les **produits couverts** (conservés pour le mapping email / leads). Des cases permettent de choisir les **types d'assets** (EM, EMA, EMB, REM, SMS) : l'outil génère d'un coup tous les noms **en versions FR et NL** (plus de sélecteur de langue), soit au nom du produit de la campagne (ex. `MKT_NEWS_ALL…`), soit **un jeu par produit couvert** (ex. `ODD_OFF_CAR…`, `ODD_OFF_BIK…` ; réglage par défaut pour les offres OFF seulement : les newsletters, documents, factures… gardent le code ALL). Les types ODD `DOC` et `DOCS` (documents, journey `ODD_DOC_ALL_…`) sont proposés, avec boutons Copy (noms, descriptions). Le nom de campagne SFMC, le `pk_campaign` (`email_sfmc_<flux>_<produit>_<campagne>_<mois>`, en minuscules), le nom du journey et le suivi de lien sont générés. Tout est enregistré en un clic dans deux DE : `DASH_Campaigns` (clé : nom de campagne SFMC + type de communication ; une même campagne ODD peut ainsi avoir plusieurs communications, chacune avec ses assets ; le nom du journey est une colonne) et `DASH_Campaign_Assets` (une ligne par email / SMS, avec sa propre description `<flux>_<produit>_<type de com.>_<campagne>_<type d'asset>_<langue>` ; jointure sur `AssetName` = nom de l'email). Enregistrer de nouveau met à jour l'ensemble (dates de création conservées) et retire les assets décochés **de la même communication** (le texte d'aide annonce leur nombre) ; un asset déjà rattaché à un autre journey n'est jamais repris (enregistrement refusé) ; supprimer une campagne retire d'abord ses assets, puis la campagne. L'attribution des leads est inchangée (ALL = tous les produits). Nouveaux réglages `campaign_de` / `campaign_name` et `campaign_assets_de` / `campaign_assets_name` (facultatifs). | Créer les deux DE, republier `cloudpage_admin.html`. |
| 28 | **Dashboard : type d'asset dans le nom des emails** : sous chaque campagne (onglet Journeys, activités par email, SMS), le type d'asset du nom (`EM`, `EMA`, `EMB`, `REM`, `SMS`) est de nouveau affiché (ex. `MKT_PROMO_CAR_BlackFriday_EM` et `MKT_PROMO_CAR_BlackFriday_REM`), pour distinguer le premier email des rappels ; FR et NL restent regroupés. | Republier `cloudpage_dashboard.html`. |

**Périodes proposées** : All periods, This month, Previous month, Last 2 months, Last 3 months, This quarter, Previous quarter, Last 6 months, This half-year, Previous half-year, Last 12 months, This year, Previous year. Chaque entrée affiche entre parenthèses les mois couverts.

### Listes de publication : à confirmer
Les requêtes 23 à 25 lisent directement les DE `List_Info` (affichée « Information »), `List_Newsletter`, `List_Promo` et `List_Survey`, et le statut de chaque membre est le champ `Status` de la DE (un membre Active absent de `_Subscribers` = « Not a subscriber »). Pour finaliser, j'ai besoin de :
1. le résultat de `SELECT TOP 5 *` sur les 4 DE (`diagnostic/D03_probe_lists.sql`, partie A) : les éventuelles colonnes de date, et les **valeurs de Status** (hypothèse : `Active` pour les membres actifs, partie B de la sonde) ;
2. si les DE ont des colonnes de date d'inscription / désinscription, les inscrits et désinscrits par mois pourront être ajoutés pour chaque liste (pour l'instant, seul All Subscribers les a ; les autres affichent « – »).
Sans dates, l'historique se construit avec un instantané par mois : la colonne « Active vs mois précédent » apparaît dès le 2ᵉ instantané.
### Rappels de sécurité
- Le token du dashboard a été collé dans une conversation : **changez-le** (page admin, onglet *Settings*).
- Si une plage d'IP temporaire a été ajoutée pour une revue (`160.79.106.0/24`), **retirez-la** de `DASH_IP_Allowlist`.

---

## 2. Mise en place

### Data Extensions à créer
| DE | Champs (PK en gras) |
|---|---|
| DASH_Journey_KPI_Daily | **JourneyName** Text(200), **SendDay** Text(10) (clé primaire sur les 2), Category Text(3), Sends, Bounces, HardBounces, Opens, UniqueClicks, Unsubscribes, Complaints (Number) : les ~45 derniers jours complets (hier inclus), écrasée chaque nuit ; alimente l'onglet Highlights |
| DASH_Journey_KPI_Monthly | **JourneyName** Text(200), **Month** Text(7), Category Text(3), Sends, Bounces, HardBounces, Opens, UniqueClicks, Unsubscribes, Complaints (Number) |
| DASH_Conversions | **LeadId** Text(18) ; une ligne par lead : JourneyName Text(200) (journey d'origine ou « (no email) »), Category Text(50), SendMonth Text(7), SendDate Text(50), LeadCreatedDate Text(50), LeadStatus Text(100), Product Text(30), LeadProduct Text(50), EmailName Text(200), OriginKind Text(1), ConvJourney Text(200), ConvEmailName Text(200), ConvSendMonth Text(7), IsConverted, DaysToLead, Opened, Clicked (Number) |
| DASH_Email_KPI_Monthly | **JourneyName** Text(200), **Month** Text(7), **EmailName** Text(200), Sends, Bounces, Opens, UniqueClicks, Unsubscribes, Complaints (Number) |
| DASH_Link_Monthly | **JourneyName** Text(200), **Month** Text(7), **RowKey** Text(32) (clé primaire composée dans cet ordre, pour des lectures rapides), EmailName Text(200), LinkName Text(300), LinkContent Text(300), UniqueClicks, TotalClicks (Number) |
| DASH_Domain_Monthly | **Domain** Text(100), **Month** Text(7), Sends, Bounces, HardBounces, Complaints (Number) |
| DASH_SMS_Monthly | **JourneyName** Text(200), **Month** Text(7), **AssetName** Text(200), Sent, Messages, UniqueRecipients, Delivered, Bounced (Number) |
| DASH_Sub_Monthly | **SubscriberKey** Text(100), **Month** Text(7), RecMkt, RecOps, OpenMkt, ClickMkt (Number) : par abonné et par mois, journeys MKT_ / Oxx_ (s'accumule, jamais écrasée) |
| DASH_Audience_Dist | **AsOf** Text(7), **Win** Text(2), **Contract** Text(3) (Yes/No), **RecBucket** Text(6), **Seg** Text(15), Subscribers, ReceivedMkt, ReceivedOps, OpensMkt, ClicksMkt, Months (Number) |
| DASH_PubList_Snapshot | **AsOf** Text(7), **ListName** Text(200), **Status** Text(20), **Contract** Text(3) (clé primaire sur les 4 champs), Subscribers (Number) : membres par liste (Information, Newsletter, Promo, Survey, All Subscribers), statut = champ Status de la DE de liste (All Subscribers : `_Subscribers`), avec ou sans contrat actif ou futur ; un instantané par mois |
| DASH_PubList_Monthly | **ListName** Text(200), **Month** Text(7), Joined, Unsubscribed (Number) : inscriptions et désinscriptions par mois, All Subscribers uniquement (s'accumule) |
| DASH_Contact_Geo | **PostalCode** Text(10), Contacts (Number), WithContract (Number), AsOf Text(10) : contacts par code postal (indication seule) ; écrasée chaque jour |
| DASH_Journey_Map | **JourneyName** Text(200) (clé primaire), **Alias** Text(100) : nom convivial des journeys Oxx, écrit par la page admin (onglet Journey names) ; les journeys au même alias sont regroupées dans le dashboard |
| DASH_Campaigns | **CampaignName** Text(200) (clé primaire, nom de campagne SFMC `<flux>_<produit>_<campagne>_<mois>`, base du `pk_campaign`) + **Comm** Text(10) (clé primaire secondaire : type de communication), JourneyName Text(200), Flow Text(3), ProductCode Text(10) (ALL, catégorie HOM / PET / VEH ou produit), Products Text(100) (produits couverts, ex. `CAR,MOT`), Campaign Text(100), Month Text(10), Created Text(10) : campagnes enregistrées par l'onglet *Campaign names* de la page admin (une ligne par campagne et type de communication) |
| DASH_Campaign_Assets | **AssetName** Text(250) (clé primaire : nom de l'email ou du SMS), CampaignName Text(200), Comm Text(10), JourneyName Text(200), ProductCode Text(10), Lang Text(2) (FR ou NL), AssetType Text(5) (EM, EMA, EMB, REM, SMS), Description Text(250), Created Text(10) : emails / SMS générés par l'onglet *Campaign names* (jointure sur `AssetName` = nom de l'email ; `CampaignName` + `Comm` retrouvent la campagne) |
| DASH_Product_Map | **Source** Text(10), **Value** Text(100), **ProductGroup** Text(30) (clé primaire sur les 3 champs) : mapping des produits (email / lead `Page_Origin__c` / contrat `Product2__c`), géré depuis la page d'administration ; **nécessaire aux requêtes 02 et 04** |
| DASH_Config | **ConfigKey** Text(50), Value Text(200) : voir « Configuration » |
| DASH_IP_Allowlist | **IPAddress** Text(50), Description Text(200) : une ligne par IP (`203.0.113.7`) ou plage IPv4 CIDR (`203.0.113.0/24`) ; IPv6 en correspondance exacte |
| DASH_Admin_Log (facultative) | **LogId** Text(40), Ts Text(25), AdminIP Text(50), Action Text(30), Target Text(100), Detail Text(200) : journal des modifications faites depuis la page d'administration |
| DASH_Conv_Leads | LeadId Text(50), Status Text(100), CreatedDate Date, LastModifiedDate Date, LeadGroup Text(50), SubFound Number, SubID Decimal(18,0) : étape A du calcul des conversions (requêtes 02a / 04a), Overwrite, sans clé primaire |
| DASH_Conv_Sends | SubID Decimal(18,0), EventDate Date, JobID Number, ListID Number, BatchID Number, JourneyName Text(200), Prod Text(30), JGroup Text(30) : étape B (02b / 04b), Overwrite, sans clé primaire ; l'étape C (02c / 04c) écrit `DASH_Conversions` en Update |
| DASH_Audit_Months (facultative) | **Metric** Text(100), **Month** Text(7) (clé primaire sur les 2 champs), N (Number) : requête 20, Overwrite ; nombre de leads, d'envois et de conversions par mois |
| DASH_Audit_Leads (facultative) | **LeadId** Text(50) (clé primaire), CreatedDate Text(10), Month Text(7), Status Text(50), PageOrigin Text(200), LeadGroup Text(50), Reason Text(150), SendsCandidate, SendsProductOk, SendsValid (Number), OriginJourney Text(200), OriginKind Text(10), OriginEmail Text(200), OriginSendDate Text(10), ConvJourney Text(200), ConvEmail Text(200), ConvSendDate Text(10) : requête 19, Overwrite ; une ligne par lead, avec la raison pour laquelle il est attribué ou non (les colonnes Origin* / Conv* peuvent rester vides : ne pas les mettre « Required ») |
| DASH_Audit_Clicks (facultative) | **LeadId** Text(50) (clé primaire), Month Text(7), Status Text(50), LeadGroup Text(50), OriginKind Text(10), OriginJourney Text(200), OriginEvidence Number, ClickJourney Text(200), ClickEvidence Number, MarketingCandidates Number, ClickedCandidates Number, Change Text(30) : requête 30, Overwrite ; compare l'origine actuelle d'un lead avec une origine qui préfère les emails cliqués (étude, voir `sql/NOTES.md`) |
| DASH_Audit_Summary (facultative) | **Month** Text(7), **Reason** Text(150) (clé primaire sur les 2 champs), Leads (Number) : requête 21, Overwrite ; leads par mois et par raison, à partir de DASH_Audit_Leads |
| DASH_Audit_Signed (facultative) | **LeadId** Text(50) (clé primaire), LeadProduct Text(50), JourneyProduct Text(50), JourneyName Text(200), EmailName Text(200), ActiveOrFutureContracts, ContractsOfTheLeadGroup (Number), Check1 Text(100) : requête 22, Overwrite ; contrats actifs ou futurs des leads Signed. Si « String or binary data would be truncated » apparaît, agrandir le champ concerné |

> **Leads et contrats** : les leads (SubscriberKey / Id commençant par `00QP`) sont exclus de la base abonnés et de la géographie (pas des KPI journeys ni des conversions). « Avec contrat » = au moins une ligne de `Contract_Salesforce_1` avec `Contact__c` = SubscriberKey et `Status__c` = `Active` ou `Future`.

### Configuration (DE `DASH_Config`) : plus rien à modifier dans les fichiers HTML
Tous les réglages sont des lignes de la DE `DASH_Config` (colonnes `ConfigKey` et `Value`, Text), modifiables depuis la page d'administration. Les fichiers de `html/` se collent tels quels. Une ligne absente = valeur par défaut. `ConfigKey` est insensible à la casse.

| ConfigKey | Exemple | Défaut | Rôle |
|---|---|---|---|
| `basic_token` | 16 à 64 caractères | – | clé du rôle **basic** : le dashboard s'ouvre avec `?k=<basic_token>` et n'affiche que les onglets accordés au rôle basic |
| `medium_token` | 16 à 64 caractères | – | clé du rôle **medium** (onglets du basic + ceux accordés au medium). Remplace l'ancien `token` |
| `admin_token` | 24 caractères ou plus | – | clé du rôle **admin** : tous les onglets, un bouton *Admin* dans l'en-tête du dashboard, et la clé de la page d'administration (sans cette ligne, elle n'écrit rien) |
| `token` | – | – | **ancienne** clé unique : lue comme clé *medium* tant que `medium_token` n'existe pas (aucune coupure à la migration). À supprimer ensuite depuis la page d'administration |
| `admin_url` | `https://.../admin` | – | adresse publiée de la page d'administration ; sans elle, pas de bouton *Admin* dans le dashboard |
| `perm_basic` / `perm_medium` / `perm_admin` | `hl,journeys,cats` | basic : `hl,journeys,cats` ; medium et admin : tous | onglets accordés à chaque rôle (écrits par la page d'administration, section *Access management* ; `-` = aucun onglet en plus du rôle inférieur) |
| `api_url` | `https://xxxx.pub.sfmc-content.com/abcdef` | **obligatoire** | URL publiée de la CloudPage API |
| `ip_de_key` / `ip_de_name` | `DASH_IP_Allowlist` | idem | Customer Key et nom de la DE des IP autorisées |
| `link_de_name` / `link_de_key` | `DASH_Link_Monthly` | idem | DE des liens (lecture rapide / repli) |
| `link_budget_ms` | `20000` | `20000` | temps maximum de lecture des liens avant résultat partiel |
| `audience_dist_de` / `contact_geo_de` | `DASH_Audience_Dist` / `DASH_Contact_Geo` | idem | DE de la base abonnés et de la géographie |
| `publist_snapshot_de` / `publist_monthly_de` | `DASH_PubList_Snapshot` / `DASH_PubList_Monthly` | idem | DE des listes de publication |
| `product_map_de` / `product_map_name` | `DASH_Product_Map` | idem | DE du mapping des produits |
| `journey_map_de` / `journey_map_name` | `DASH_Journey_Map` | idem | DE du mapping des journeys (noms conviviaux) |
| `campaign_de` / `campaign_name` | `DASH_Campaigns` | idem | DE des campagnes enregistrées (outil de nommage) |
| `campaign_assets_de` / `campaign_assets_name` | `DASH_Campaign_Assets` | idem | DE des emails / SMS générés (outil de nommage) |
| `admin_log_de` | `DASH_Admin_Log` | idem | DE du journal des modifications (facultative) |
| `asset_strip_extra` | `Preview;Test` | – | textes supplémentaires retirés des noms d'e-mails / assets, séparés par `;` |
| `alert_drop_pct` / `alert_min_sends` / `alert_min_days` | `15` / `500` / `3` | idem | seuils des alertes de volume |
| `reco_min_sends` / `reco_min_leads` / `reco_gap_pt` | `1000` / `30` / `5` | idem | onglet Recommendations : volume minimum d'emails délivrés, nombre minimum de leads, écart relatif en % (par défaut 10 %) qui déclenche une recommandation |
| `label_type_<CODE>` / `label_product_<CODE>` | `Promotional` / `Car` | – | libellés lisibles (ex. `label_type_PROMO`) |
| `linkmap_<NNN>` | `view.belfiusdirect.be => ReadOnline` | – | règles de noms de liens (gérées par l'onglet *Link names*) |

La DE doit s'appeler **DASH_Config** (nom et Customer Key). Le dashboard s'ouvre avec `https://.../dashboard?k=<token>` ; sans `?k=` correct, l'API répond `unauthorized`. Les erreurs de lecture apparaissent dans la ligne `Diagnostic` de la page « Access denied ».

### Automation Studio : classement et ordre des requêtes
Les requêtes sont classées par dossier, et **le numéro dans le nom donne l'ordre d'exécution** (Q = quotidien, B = backfill, A = audit, D = diagnostic). Dans Automation Studio, donnez à chaque activité de requête le nom du fichier (sans `.sql`) : l'ordre alphabétique est alors l'ordre de run.

**Automation quotidienne** (`sql/quotidien/`, dans cet ordre)

| Ordre | Fichier | DE cible | Mode | Dépend de |
|---|---|---|---|---|
| Q01 | `Q01_journey_kpi_monthly.sql` | DASH_Journey_KPI_Monthly | Update | – |
| Q02 | `Q02_journey_map.sql` | DASH_Journey_Map | Update | Q01 (lit DASH_Journey_KPI_Monthly) |
| Q03 | `Q03_journey_kpi_daily.sql` | DASH_Journey_KPI_Daily | **Overwrite** | – (une exécution par jour) |
| Q04 | `Q04_email_kpi_monthly.sql` | DASH_Email_KPI_Monthly | Update | – |
| Q05 | `Q05_link_clicks_monthly.sql` | DASH_Link_Monthly | Update | – |
| Q06 | `Q06_domain_monthly.sql` | DASH_Domain_Monthly | Update | – |
| Q07 | `Q07_sms_monthly.sql` | DASH_SMS_Monthly | Update | – |
| Q08 | `Q08_sub_monthly.sql` | DASH_Sub_Monthly | Update | – |
| Q09 | `Q09_audience_dist.sql` | DASH_Audience_Dist | Update | Q08 |
| Q10 | `Q10_audience_geo.sql` | DASH_Contact_Geo | **Overwrite** | – (ne lit que `Contact_Salesforce_1`) |
| Q11 | `Q11_publist_snapshot.sql` | DASH_PubList_Snapshot | Update | – |
| Q12 | `Q12_publist_monthly.sql` | DASH_PubList_Monthly | Update | – |
| Q13 | `Q13_conv_leads.sql` | DASH_Conv_Leads | **Overwrite** | – (conversions, étape 1/3) |
| Q14 | `Q14_conv_sends.sql` | DASH_Conv_Sends | **Overwrite** | Q13 (étape 2/3) |
| Q15 | `Q15_conv_attribution.sql` | DASH_Conversions | Update | Q13 et Q14 (étape 3/3) |

**Premier chargement et rattrapages** (`sql/backfill/`, Run Once, mêmes DE cibles en mode Update sauf indication)

| Ordre | Fichier | Équivalent quotidien |
|---|---|---|
| B01 | `B01_journey_kpi.sql` | Q01 |
| B02 | `B02_email_kpi.sql` | Q04 |
| B03 | `B03_link_clicks.sql` | Q05 (Overwrite la première fois si les noms de liens ont changé) |
| B04 | `B04_domain.sql` | Q06 |
| B05 | `B05_sms.sql` | Q07 |
| B06 | `B06_sub_monthly.sql` | Q08 |
| B07 | `B07_publist_monthly.sql` | Q12 |
| B08 | `B08_conv_leads.sql` | Q13 |
| B09 | `B09_conv_sends.sql` | Q14 |
| B10 | `B10_conv_attribution.sql` | Q15 |

Chaque backfill est identique à sa requête quotidienne, aux dates près. Lancer B01 à B07 dans n'importe quel ordre ; B08, B09 et B10 **dans l'ordre**. Si le délai de 30 minutes est atteint, chaque fichier peut être découpé par mois (tableau de dates dans `sql/NOTES.md`).

**Audits** (`sql/audit/`, à la demande, jamais dans l'automation quotidienne) : `A01_audit_months`, puis `A02_audit_leads` (un mois à la fois), puis `A03_audit_summary` et `A04_audit_signed` (après A02), et `A05_audit_click_origin` (étude des emails cliqués).
**Diagnostics** (`sql/diagnostic/`, Query Studio uniquement) : `D01_diagnostics`, `D02_probes`, `D03_probe_lists` aident à comprendre un résultat vide.
**Archive** (`sql/archive/`) : les deux anciennes requêtes de conversions en une seule requête (`02_conversions_requete_unique.sql`, `04_backfill_conversions_requete_unique.sql`). **Elles ne doivent pas tourner en même temps que Q13 à Q15 / B08 à B10** (même DE cible `DASH_Conversions`, calcul identique) : on garde l'un ou l'autre, et le découpage en trois étapes remplace la requête unique. Les supprimer d'Automation Studio, puis du dépôt, une fois Q13 à Q15 validées.

Les fichiers SQL n'ont aucun commentaire (Automation Studio les refuse parfois) : voir `sql/NOTES.md`, qui contient aussi la correspondance entre les anciens numéros (01 à 30, utilisés dans cette documentation et dans d'anciens messages) et les nouveaux noms.

### CloudPages
1. **API** : coller `html/cloudpage_api.html`, publier, noter l'URL.
2. **Dashboard** : coller `html/cloudpage_dashboard.html`, puis ajouter l'URL de l'API dans `DASH_Config` (ligne `api_url`). Accès : `https://.../dashboard?k=<token>`.
3. **Administration** (facultatif) : coller `html/cloudpage_admin.html` (voir section 4).

### Contrôle d'accès (IP + token)
Les pages vérifient `Platform.Request.ClientIP` contre `DASH_IP_Allowlist` à chaque requête (fail closed : DE vide ou absente = accès refusé) ; la page de refus affiche l'IP détectée. La clé `?k=` reste exigée en plus.

### Rôles et droits par onglet (basic / medium / admin)
Trois clés, trois rôles : le lien du dashboard contient la clé du rôle (`?k=<clé>`). Chaque rôle ouvre un jeu d'onglets (Highlights, Journeys, Categories, Conversions, Journey analysis, Insights, Recommendations, Alerts, SMS) ; un rôle a toujours les onglets du rôle inférieur (basic ⊆ medium ⊆ admin). Par défaut : **basic** = Highlights, Journeys, Categories ; **medium** et **admin** = tous. Le rôle **admin** voit en plus un bouton *Admin* qui ouvre la page d'administration avec la même clé (réglage `admin_url`).
- **Réglage** : page d'administration → *Settings* → *Access keys* (les 3 clés) et *Access management* (une case par onglet et par rôle ; les onglets hérités du rôle inférieur sont cochés et grisés). Une clé ne peut pas servir à deux rôles.
- **Appliqué côté serveur** : l'API refuse (`forbidden`) les données d'un onglet non accordé (leads, emails, domaines, audience, SMS, liens, quotidien, sender), ce n'est pas seulement un masquage dans la page. Les cartes *Alerts* / *Recommendations* de Highlights n'apparaissent que si le rôle a ces onglets.
- **Migration** : l'ancien `token` continue de fonctionner comme clé *medium* ; créer `medium_token` (et `basic_token` si besoin) puis supprimer `token`. Republier **ensemble** les trois fichiers (`cloudpage_api.html`, `cloudpage_dashboard.html`, `cloudpage_admin.html`) : avec une ancienne API, le dashboard affiche tous les onglets comme avant.

### Fuseau horaire
Data Views et `GETDATE()` = CST fixe (UTC-6). Les requêtes convertissent en CET/CEST (Europe/Brussels) via `TODATETIMEOFFSET(..., '-06:00') AT TIME ZONE 'Central European Standard Time'` : mois d'envoi, dates de leads et délais sont en heure belge. « Data as of » et les périodes relatives (ce mois-ci, ce trimestre…) suivent aussi l'heure belge.

---

## 3. Le dashboard

### Barre de filtres et période
Une liste **Period** remplace les anciens *From / To*. Elle propose : toutes les périodes, ce mois-ci, le mois précédent, les 2 derniers mois, les 3 derniers mois, ce trimestre, le trimestre précédent, les 6 derniers mois, ce semestre, le semestre précédent, les 12 derniers mois, cette année, l'année précédente. Une ligne de contexte sous la barre rappelle la période et les filtres appliqués. Les filtres, l'onglet, la période et le mode d'affichage sont conservés dans l'adresse (après le `#`), ce qui permet de partager une vue.

### Onglets
- **Journeys** : triées de la plus récente à la plus ancienne ; Campaign, Month (mois couvert, ou mois d'envoi pour les journeys « ongoing »), Family, Type, Product. Chaque journey se déplie pour afficher ses emails avec leur propre type et produit. Par défaut les tableaux affichent les ratios ; le bouton *All columns* ajoute les volumes.
- **Categories** : vue par préfixe, type de campagne ou produit.
- **Conversions (leads)** : attribution « leads d'abord » (voir plus bas), même détail par activité email.
- **Journey analysis** : une journey en détail (choisie avec la liste de recherche) : langues FR/NL, emails, KPI, liens groupés par email (chargés à la demande). Une seconde liste « Compare with » compare deux journeys (tableau côte à côte, différence, graphique d'engagement).
- **Insights** : *Deliverability* (top 5 domaines et journeys, chiffres comparés aux références de Google, Yahoo et Microsoft), *Subscriber base* (3, 6 ou 12 mois précédents, avec ou sans contrat actif ou futur), *Publication lists* (abonnés, désinscrits, inscriptions et désinscriptions par liste), *Geography* (carte de Belgique par province ou code postal, contacts avec ou sans contrat).
- **Recommendations** : constats classés « Fix » (à corriger), « Watch » (à surveiller) et « Insight », par catégorie (Deliverability, Performance, Leads, Audience), chacun avec le chiffre à l'appui, une action suggérée et un lien vers les données. Une règle ne se déclenche que si le volume est suffisant ; ce sont des pistes à vérifier, pas des preuves (l'attribution des leads est une approximation et 6 mois d'historique ne montrent pas la saisonnalité).
- **Alerts** : volume du mois en cours comparé au mois précédent au prorata des jours écoulés (seuils dans `DASH_Config`).
- **SMS** : par journey et asset.

### Conventions de nommage
`MKT|Oxx_TYPE_PRODUIT_Nom de campagne_mmyyyy|ongoing` est lu côté navigateur. Pour les emails : `MKT|Oxx_Type_Produit_Campagne[-info]_FR|NL_EMx_mmyyyy|ongoing`. Avant tout regroupement, les mentions `-vxx-xx`, `-xx-xx`, `-PDF` et le texte `Website` (ainsi que `asset_strip_extra`) sont retirés pour regrouper les emails identiques. BIKE devient BIK ; pour PET et HOM, le détail cat/dog ou renters/owner est lu dans le nom. Noms non conformes → `n/a`.

### Leads : attribution « leads d'abord »
Tous les leads de `Lead_Salesforce_1` sont listés puis comparés aux emails reçus (le produit de l'email doit correspondre à celui du lead, ou être ALL) :
- **généré après un email marketing** (MKT_XSELL / PROMO / NEWS, OCX_XSELL) : dernier email reçu dans les 30 jours avant la création ;
- **a déclenché un email opérationnel** (OCL, ODO, ODD_OFF) : premier de ces emails dans les 30 jours après la création ;
- **sans email** : ligne « (no email) ».
Un lead **Signed** est crédité au **dernier email reçu avant `LastModifiedDate`**, dans la limite de validité du lead (70 jours après la création, ou 8 semaines après le premier email d'offre ODD_OFF si c'est plus tard). Détail et migration : `sql/NOTES.md`.

### Base abonnés et carte
- Les Data Views ne gardent qu'environ 6 mois : `DASH_Sub_Monthly` accumule, par abonné et par mois, les emails reçus et l'engagement ; la fenêtre de 12 mois se complète avec le temps.
- **Carte** : contours des 11 provinces belges et correspondance code postal → province, inclus dans `html/cloudpage_dashboard.html` (21 Ko, tracés compactés et décodés par le navigateur ; sources GeoNames CC BY 4.0 et Natural Earth, domaine public). La vue par zones de codes postaux a été retirée ; les données par code postal restent dans `DASH_Contact_Geo`. Pour régénérer : `python3 tools/build_geo.py` puis `python3 tools/inject_geo.py`.
- **Géographie** : nombre de contacts par code postal belge à 4 chiffres (les autres sont comptés « sans code postal utilisable »), sans lien avec les envois ni l'engagement.

### Accessibilité et confort
Contrastes, séries de graphiques distinguées par la forme, texte alternatif sur les graphiques, onglets et tris au clavier (`aria-sort`), zones de tableau défilables au clavier, états de chargement / erreur annoncés, première colonne figée, cartes KPI avec écart par rapport à la période précédente de même durée, thème clair et sombre, compatibilité Chromium (Edge, Chrome) et WebKit (Safari). L'affichage mobile n'est pas optimisé (usage prévu sur laptop).

---

## 4. Page d'administration (`html/cloudpage_admin.html`)
Une CloudPage séparée, en **cinq onglets** (l'onglet ouvert est conservé dans l'adresse) :
- *IP allowlist* : ajouter ou supprimer une adresse IPv4, une plage IPv4 (CIDR) ou une IPv6 ; les adresses sont affichées anonymisées (`xxx.xxx.113.7`, `xxx.xxx.2.0/24`) dans la page, les messages et la page « Access denied » ; la liste complète reste dans la DE `DASH_IP_Allowlist` ;
- *Settings* : réglages de `DASH_Config` en sections repliables, avec valeur par défaut, repère « custom » et bouton *Reset* ;
- *Friendly labels* : libellés des types de campagne et des produits ;
- *Link names* : règles « motif d'adresse = nom » (`*` = joker, le motif le plus long l'emporte), appliquées immédiatement dans Journey analysis ;
- *Product mapping* : groupes de produits reliant le produit de l'email, `Page_Origin__c` du lead et `Product2__c` du contrat (DE `DASH_Product_Map`) ; lu par les requêtes 02 et 04.

**Mise en route** (une seule fois) : créer la CloudPage, y coller le fichier, ajouter dans `DASH_Config` la ligne `admin_token` (24 caractères ou plus). La page s'ouvre avec `https://.../admin?k=<admin_token>`.

**Sécurité** : accès réservé à une IP autorisée **et** à la clé d'administration (différente des clés du dashboard) ; `basic_token`, `medium_token`, `admin_token` (et l'ancien `token`) ne sont jamais renvoyés au navigateur ni journalisés ; seuls les réglages connus sont modifiables et chaque valeur est validée ; garde-fous anti-verrouillage (on ne peut pas supprimer sa propre IP ni pointer vers une DE illisible) ; chaque écriture est vérifiée par relecture et journalisée dans `DASH_Admin_Log` si elle existe ; confirmations de suppression dans une boîte de dialogue native.
