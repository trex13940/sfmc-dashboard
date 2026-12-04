# Revue design (UX/UI) – dashboard et page admin

Agent : sfmc-ux-ui. Date : 2026-12-04. Aucun fichier du projet n'a été modifié.
Périmètre : HTML/CSS/JS client de `html/cloudpage_dashboard.html` et de `admin_template.html` (source de `cloudpage_admin.html`).
Captures lues : `screenshots/00` à `32` (dossier clone). Captures complémentaires générées par moi (dossier de travail, hors projet) : `scratchpad/rv/out/` (dashboard sombre, infobulles, mobile Journeys, admin mobile 390 px, prototype de correctifs Chart.js).

Légende : « relevé » = valeur lue dans une source citée ; « mesuré » = calculé par moi à partir des valeurs du code ; « à confirmer » = non vérifiable depuis ici.

---

## 1. Référentiel de marque

### 1.1 Source et méthode
- Page d'accueil `https://www.belfiusdirect.be/fr` (HTTP 200, relevée aujourd'hui) puis sa feuille de style `https://www.belfiusdirect.be/dist/css/index.css?hash=c7deed6afe8a2f2b` (relevée par curl, car WebFetch ne renvoie que le texte).
- Attention : ce CSS est un Bootstrap personnalisé qui contient plusieurs valeurs pour un même jeton (thèmes). Quand il y en a deux, je les cite toutes les deux.
- `https://www.belfius.be/direct-insurances` renvoie 404 (ce n'est pas le bon domaine). Le funnel de souscription (cité dans le commentaire du CSS des pages) n'a pas été relevé : « à confirmer ».

### 1.2 Tokens relevés
| Élément | Valeur relevée | Source |
|---|---|---|
| Rouge de marque (liens, boutons) | `#C30045` | `--bs-btn-red`, `--bs-link-color` (index.css) |
| Rouge « primary » alternatif | `#E80953` (aussi `rgb(195,0,69)` dans un autre bloc) | `--bs-primary`, `--bs-primary-rgb` |
| Rouge survol lien | `#9c0037` | `--bs-link-hover-color` |
| Danger | `#e0004d` (et `#dc3545` Bootstrap) | `--bs-danger` |
| Bleu nuit (texte, secondaire) | `#1d2948` | `--bs-secondary`, `--bs-body-color`, `.form-control` color |
| Texte alternatif | `#363b45` | `--body-color` |
| Noir | `#101820` | `--bs-black`, `--bs-dark` |
| Gris clair | `#e8ebed` (gray-100), `#f3f3f4` (light) | `--bs-gray-100`, `--bs-light` |
| Succès / avertissement | `#a4d65e` / `#ff8674` (clairs, pas utilisables en texte) | `--bs-success`, `--bs-warning` |
| Rayon cartes, alertes, menus, accordéons | `1rem` | `--bs-card-border-radius`, `--bs-alert-border-radius`, `--bs-dropdown-border-radius` |
| Rayon pilule | `50rem` | `--bs-border-radius-pill` |
| Rayon boutons | `1rem` (taille large) et `.25rem` selon la variante : classe du bouton principal à confirmer | `.btn{...}` (2 règles) |
| Rayon champs | `.5rem`, bordure `1px #f3f3f4`, texte `1.0625rem` | `.form-control`, `.form-select` |
| Ombre | `0 .5rem 1rem rgba(29,41,72,.08)` (et `.shadow-sm` `0 .125rem .25rem` même teinte) | `.shadow`, `--bs-dropdown-box-shadow` |
| Focus | `outline:2px solid #E80953` (ou `#C30045`), `outline-offset:2px`, `box-shadow:0 0 0 4px #fff` | règles `:focus-visible` |
| Police | `Belfius21` (woff2 sur le site, graisses 300/400/500/600/900) puis `Montserrat` (Google Fonts) puis `arial` ; le corps de texte Bootstrap utilise la pile système `system-ui,-apple-system,"Segoe UI",Roboto,"Helvetica Neue","Noto Sans","Liberation Sans",Arial,sans-serif` | `@font-face`, `--bs-font-sans-serif` |
| Taille / interligne corps | `1.0625rem` (17 px) ou `1rem`, interligne `1.5` | `--bs-body-font-size`, `--bs-body-line-height` |
| H1 | `2.125rem/2.625rem` poids 600 (mobile), `3.25rem/3.75rem` (bureau) | règle `h1` |
| Badge | rayon 0, poids 900, `.875rem` | `.badge` |
| Mode sombre | aucun relevé (le site ne semble pas en proposer) | à confirmer |

### 1.3 Écarts entre le site de la marque et les deux pages
| # | Sujet | Site (relevé) | Pages (code) | Verdict |
|---|---|---|---|---|
| E1 | Police | `Belfius21` chargée par `@font-face` depuis `/dist/fonts/` | `--font:'Belfius21',Helvetica,Arial,sans-serif` mais **aucun `@font-face`** : le nom n'existe pas chez le lecteur, le rendu est Helvetica/Arial (Liberation Sans dans mes captures) | Écart réel. Charger la police de la marque depuis le site = police sous licence + dépendance externe : à valider par le métier / la marque. À défaut, aligner la pile sur celle du corps de texte du site (voir R7). |
| E2 | Couleur de texte | `#1d2948` (bleu nuit) | `--ink/--fg:#101820` (noir de marque, relevé aussi) | Écart faible. Garder `#101820` (contraste plus fort) ; à valider : bleu nuit pour les titres ? |
| E3 | Ombres | bleutées, douces : `0 .5rem 1rem rgba(29,41,72,.08)` | `--shadow:0 0 18px rgba(0,0,0,.10)` et `--shadow-tile:0 5px 5px rgba(0,0,0,.10)` (noir pur, plus dense) | Écart faible, visible sur les cartes KPI (R15). |
| E4 | Champs de formulaire | bordure `1px #f3f3f4` (contraste ~1,1:1) | bordure `2px #7b8794` (mesuré 3,66:1) | Écart **voulu et à conserver** (WCAG 1.4.11 exige 3:1). Rayon `12px` (site `8px`) : acceptable. |
| E5 | Focus | rouge `#E80953`/`#C30045` | violet `#ad0cdf` (mesuré 5,0:1 sur le fond) | Écart **voulu et à conserver** : un anneau rouge serait invisible sur l'en-tête rouge et peu distinct des champs rouges. |
| E6 | Rayons cartes/menus | `1rem` | `16px` | Conforme. |
| E7 | Boutons | pilule (`50rem`) / `1rem` selon variante | pilule `25px` (primaire), `20px` (secondaire) | Conforme dans l'esprit ; rayon exact du bouton principal à confirmer. |
| E8 | Rouge de marque | `#C30045` (liens/boutons), `#E80953` (primary) | `--red:#c30045` | Conforme. `#E80953` n'est utilisé nulle part : normal (contraste 4,3:1 sur blanc, insuffisant en texte). |
| E9 | En-tête | non relevé (page produit, pas une application) | bandeau plein `#c30045` de 124 px de haut | Choix de l'équipe, pas d'écart démontrable. Voir R20 (hauteur). |
| E10 | Mode sombre | non relevé | présent, rose clair `#ff5c8a` / `#ff7da3` | Extension propre aux pages ; à valider côté marque. |

---

## 2. Audit synthétique

### 2.1 Points solides (à ne pas casser)
- Hiérarchie des cartes KPI à deux niveaux (4 grandes à 2 rem, 4 à 7 petites à 1,1 rem) : lecture en 2 secondes (`00_highlights`, `01_journeys`).
- Tableaux : chiffres alignés à droite avec `tabular-nums`, premier colonne figée, ombre de défilement horizontal, en-têtes triables avec flèche + couleur (pas la couleur seule).
- Pastilles Fix/Watch/OK : texte + contour, pas seulement la couleur.
- Contrastes de base corrects (mesurés) : blanc sur `#c30045` 6,16:1 ; sous-titre en-tête (blanc 85 %) 4,68:1 ; `--mute` sur blanc 6,31:1 ; `--ok-text` 5,36:1 ; `--err-text` 6,22:1 ; texte `#a86600` des pastilles Watch 4,60:1.
- États de chargement (squelette `body.loading`), d'erreur (`#errBox`, bouton Retry) et vides (« Too early in the month… ») présents.
- Admin : cartes repliées par défaut, Settings en premier, matrice de droits lisible, cases à cocher avec `aria-label` (« Basic role: Journeys »).

### 2.2 Problèmes constatés (résumé)
Dashboard : infobulles des graphiques non formatées (`0.376`, `17,145`) ; troisième carte de graphique vide sur Conversions ; lignes enfants et ligne TOTAL de la même teinte rose ; barres « blanches » et courbes sparkline trop faibles en mode sombre ; effet de survol « cliquable » sur des cartes qui ne le sont pas ; barre de filtres dont la mise en ligne dépend de la longueur des libellés ; notes de bas de page de 4 à 6 lignes ; mobile : cartes KPI et graphiques très hauts, listes déroulantes de largeurs différentes, onglets Insights sur 3 lignes ; liseré gauche des recommandations qui forme un croissant ; carte Belgique : étiquettes en superposition, classe la plus basse quasi invisible en sombre.
Admin : en-tête décalé de 24 px par rapport aux cartes ; règle mobile qui **masque la 2ᵉ colonne de tous les tableaux** (vérifié par capture 390 px) ; 8 boutons Save pleins rouges identiques par page ; bandeaux roses des boîtes repliées trop présents ; noms de journeys monospace coupés en plein mot.

---

## 3. Recommandations

Chaque fiche : **Où** / **Problème** / **Spécification** / **Effet** / **Risque**.
Les numéros R1 à R30 sont stables ; l'ordre d'application conseillé est en section 4.

### 3.1 PRIORITAIRE (gain net, faible risque)

#### R1. Infobulles des graphiques : format belge et % (dashboard)
- **Où** : `drawCharts()` (ligne ~830), objet `options.plugins`. Tous les graphiques Chart.js.
- **Problème** : aucune configuration `tooltip`. Chart.js affiche la valeur brute : « Open %: 0.376 » (ratio, point décimal) et « Sends: 17,145 » (séparateur anglo-saxon). Mesuré en rendu : `rv/out/l_tooltip_pct.png`, `rv/out/d_tooltip_dark.png`. Contredit la règle « tout en % » et le format belge.
- **Spécification** (testée sur copie, rendu : « Open %: 37,6 % ») :
  ```js
  plugins:{ ..., tooltip:{ callbacks:{ label: c => { const v = c.parsed[d.horizontal?'x':'y']; return ' '+c.dataset.label+' : '+(v==null ? '–' : fmt(v)); } } } }
  ```
  `fmt` existe déjà dans la fonction (`d.pct ? fx1(v*100)+' %' : NF.format(v)`). Pour le titre de l'infobulle, rien à changer.
  Ajouter aussi : `Chart.defaults.plugins.tooltip.padding = 10; Chart.defaults.plugins.tooltip.cornerRadius = 10;` (cohérent avec `.tip`, rayon 10 px).
- **Effet** : cohérence totale des nombres avec les tableaux et les cartes.
- **Risque** : faible. À vérifier : graphiques à deux axes (`s.right`) dont l'axe droit aurait une unité différente de `d.pct` (le même `fmt` est appliqué à tous les axes dans le code actuel, donc pas de régression par rapport aux graduations). Contrôler les graphiques horizontaux et empilés (Engagement mix) : `parsed.x`.

#### R2. Carte de graphique vide sur Conversions (dashboard)
- **Où** : `#charts` (ligne 403, 3 cartes `c1`, `c2`, `c2b`), alimenté par `drawCharts([...])` ligne ~942 qui n'en dessine que 2.
- **Problème** : `04_conversions.png` : la 3ᵉ carte est un grand rectangle blanc vide (260 px) à droite des deux graphiques.
- **Spécification** : en fin de `drawCharts`, ajouter  
  `const c3 = document.getElementById('c2b'); if (c3) c3.closest('.card').hidden = !ids.includes('c2b');`  
  (la règle globale `[hidden]{display:none!important}` existe déjà). Les deux cartes restantes se partagent la largeur (`repeat(auto-fit,minmax(320px,1fr))`).
- **Effet** : suppression d'un trou visuel sur l'onglet Conversions ; le tableau remonte de 0 px mais la page paraît finie.
- **Risque** : très faible. Penser à la ré-affichage quand on repasse sur Journeys/Categories (la condition ci-dessus s'en charge car `ids` contient `c2b` dans ces vues).

#### R3. Lignes enfants vs ligne TOTAL (dashboard)
- **Où** : CSS `tr.child td`, `.wrap tr.child td:first-child`, `tr.tot td`, `tbody tr:hover td`.
- **Problème** : `02_journeys_expanded.png`, `05_conversions_expanded.png` : la ligne TOTAL et les lignes dépliées ont le **même** rose `--pink-bg` (#fff5f8) ; en défilant, on ne distingue plus la synthèse du détail.
- **Spécification** : nouveau token `--sub-bg`. Clair : `#f6f7f8` (= `--bg`). Sombre : `#1f2a36`.
  ```css
  :root{--sub-bg:#f6f7f8}
  @media (prefers-color-scheme:dark){:root{--sub-bg:#1f2a36}}
  tr.child td,.wrap tr.child td:first-child{background:var(--sub-bg)}
  tr.child:hover td,.wrap tr.child:hover td:first-child{background:var(--pink-bg)}   /* au lieu de --pink-light / #3a2430 */
  ```
  Garder le rose uniquement pour TOTAL (`tr.tot td`) et le survol. Supprimer les deux blocs `@media dark` `tr.child:hover td{background:#3a2430}`.
- **Effet** : TOTAL = seule ligne teintée, le détail se lit comme un sous-niveau neutre. Réserve le rose à « survol / total ».
- **Risque** : faible (aucune logique). Vérifier le contraste du texte `--mute` sur `#f6f7f8` (mesuré 5,89:1) et sur `#1f2a36` (> 6:1).

#### R4. Palette des graphiques en mode sombre et sparklines (dashboard)
- **Où** : `PAL_D` (ligne 531), `.card .sp polyline{stroke:var(--red)}`, `.card .sp circle{fill:var(--red)}`.
- **Problème** : `rv/out/d_journeys_dark.png` : la série « Opens / CTOR » est **blanche** `#eef0f2`, la plus lumineuse de la page : elle écrase la série principale rose. Les sparklines des cartes utilisent `--red` `#c30045` sur la carte sombre : mesuré 2,64:1 (< 3:1 d'un élément graphique). Visible sur `24_highlights_dark_mode.png`.
- **Spécification** :
  - `PAL_D = ['#ff7da3','#9fb3c8','#6cb8ee','#7fd36a','#d28bff']` (seule la 2ᵉ valeur change : `#9fb3c8`, gris-bleu, contraste > 7:1 sur `#18212b`, mesure à refaire en rendu).
  - `.card .sp polyline{stroke:var(--acc)} .card .sp circle{fill:var(--acc)}` (`--acc` vaut `#c30045` en clair et `#ff5c8a` en sombre : 5,54:1 mesuré).
- **Effet** : la série principale redevient dominante ; sparklines lisibles.
- **Risque** : faible. Contrôler les autres usages de `PAL_D[1]` (graphes Engagement mix : couleurs propres, non touchées).

#### R5. Alignement en-tête / contenu (les deux pages)
- **Où** : dashboard `header>*{max-width:1500px}` et `main{max-width:1500px;padding:20px 24px}` ; admin `header>*{max-width:1000px}` et `main{max-width:1000px;padding:20px 24px 70px}`.
- **Problème** : `main` mesure 1500/1000 px **padding inclus** (box-sizing: border-box), l'en-tête mesure 1500/1000 px de **contenu**. Résultat : sur l'admin (capture `18_admin_settings.png`) le titre et les onglets commencent à x=100 alors que la carte commence à x=124 : décalage de 24 px, visible à toute largeur ≥ 1048 px. Sur le dashboard, le décalage apparaît à partir de 1548 px (écrans larges) ; il est nul sur mes captures à 1440 px.
- **Spécification** :
  - admin : `header>*{max-width:952px}`
  - dashboard : `header>*{max-width:1452px}`
  (valeur = `max-width` de `main` moins ses 2 × 24 px de padding). Le filet blanc `.tabrow` / `.tabs` suit automatiquement.
- **Effet** : bord gauche unique sur toute la page, tous écrans.
- **Risque** : très faible.

#### R6. Admin mobile : une colonne de chaque tableau disparaît (admin)
- **Où** : `admin_template.html` ligne 528 : `@media (max-width:760px){... th:nth-child(2),td:nth-child(2){display:none}}`.
- **Problème** : la règle vise **tous** les tableaux. Capture 390 px (`rv/out/am_prod.png`, `am_jn.png`) : « Product mapping » perd la colonne Email ; « Journey names » perd la colonne **Journey** (on voit des champs « Friendly name » sans savoir à quel journey ils se rapportent) et la page déborde en largeur (463 px de large pour 390 px d'écran) ; la matrice de droits perd la colonne Basic ; Friendly labels perd Label ; IP allowlist perd l'adresse.
- **Spécification** : supprimer la règle `th:nth-child(2),td:nth-child(2)`. À la place :
  ```css
  .tblwrap{overflow-x:auto}                 /* à ajouter autour de chaque <table> généré, ou sur les conteneurs #tIp,#tLab,#tLink,#jnBox,#pmBox,#tPerm */
  @media (max-width:760px){
    td,th{padding:8px 6px}
    .inl{flex-wrap:wrap}
    #jnBox td:nth-child(4),#jnBox th:nth-child(4){display:none}   /* uniquement « Reported as », si on veut gagner de la place */
  }
  ```
  L'administrateur étant seul et sur ordinateur, un défilement horizontal du tableau est acceptable ; l'essentiel est de ne rien masquer silencieusement.
- **Effet** : plus d'information perdue, plus de débordement de page.
- **Risque** : faible. Tester les 6 onglets à 390 px.

#### R7. Pas de carte « cliquable » quand elle ne l'est pas (dashboard)
- **Où** : `.card:hover{transform:scale(1.015);border-color:var(--red)}` et `.cards.tiered .card.sec:hover`.
- **Problème** : toutes les cartes KPI grossissent et prennent un contour rouge au survol, mais seules celles avec `data-go` mènent quelque part (`.card[data-go]{cursor:pointer}`). Faux signal d'interactivité sur Journeys, Categories, Insights, SMS.
- **Spécification** :
  ```css
  .card:hover{transform:none;border-color:transparent}
  .card[data-go]:hover{transform:scale(1.015);border-color:var(--red)}
  .cards.tiered .card.sec:hover{border-color:var(--line)}
  .cards.tiered .card.sec[data-go]:hover{border-color:var(--red)}
  @media (prefers-reduced-motion:reduce){.card[data-go]:hover{transform:none}}
  ```
  Les règles `.charts .card:hover`, `.two .card:hover`, `.mapcard:hover` deviennent inutiles (à retirer ou à laisser).
- **Effet** : le survol redevient une information. Ajoute aussi le respect de `prefers-reduced-motion` (manque actuellement pour le `scale`).
- **Risque** : faible. Si des cartes à `data-go` sont ajoutées par JS après coup, le sélecteur marche quand même.

#### R8. Graphiques : légende redondante, barres trop larges, marqueurs de légende surdimensionnés (dashboard)
- **Où** : `drawCharts()`, `options.plugins.legend` et définition des datasets.
- **Problème** :
  - `01_journeys.png` : « Open rate by month » est une série unique avec légende « Open % » (le titre le dit déjà) ; avec 2 mois, deux barres de 130 px de large.
  - `28_insights_sender_rating.png` : en courbes, les marqueurs de légende sont des disques de ~17 px, plus gros que le texte ; la légende prend 2 lignes dans la 2ᵉ carte.
- **Spécification** (testé sur copie, la légende disparaît et la barre se réduit à 56 px) :
  ```js
  legend:{ display:d.sets.length>1, position:'bottom', labels:{ usePointStyle:!bar, boxWidth:10, boxHeight:10, pointStyleWidth:10 } }
  // et dans chaque dataset :
  maxBarThickness: bar ? 56 : undefined
  ```
  `boxHeight`/`pointStyleWidth` : à contrôler en rendu sur l'onglet Sender rating (je n'ai pas pu le vérifier faute de jeu de données `sender` dans mes captures ; si les disques restent gros, ajouter `font:{size:11}` dans `labels`).
- **Effet** : légendes plus sobres, barres proportionnées quand il y a peu de mois.
- **Risque** : faible. Une série unique n'a plus de légende : le titre du graphique doit contenir l'unité (c'est le cas : « Open rate by month »).

### 3.2 RECOMMANDÉ

#### R9. Barre de filtres : stabiliser la mise en ligne et regrouper les actions (dashboard)
- **Où** : `.bar`, `#filtBar`, `.bar .acts`, `select,input{min-width:120px;max-width:420px}`.
- **Problème** : la largeur des listes dépend du texte des options. Même écran 1440 px : `01_journeys.png` met View et Export CSV sur une 2ᵉ ligne isolée (bouton « View » plus petit, texte remonté), `d_journeys_dark.png` les met sur la 1ʳᵉ. Sur Categories/Conversions la recherche tombe seule à la ligne (`03`, `04`). La barre change de silhouette d'un onglet à l'autre.
- **Spécification** :
  ```css
  .bar select{width:clamp(140px,14vw,200px)}          /* Family, Type, Product, Granularity, View by, Group by */
  .bar select#fPer{width:clamp(200px,22vw,300px)}     /* Period (nom d'id à adapter) */
  .bar input[type=search],.bar #fSearch{width:clamp(160px,16vw,240px)}
  .bar .acts{margin-left:auto;flex:none}
  .bar>label,.bar>div{flex:0 0 auto}
  ```
  Option plus structurante (à valider) : sortir Search + View + Export CSV de la carte des filtres et les placer sur une ligne d'outils juste au-dessus du tableau, à droite (`.tbltools{display:flex;gap:12px;justify-content:flex-end;margin:0 0 8px}`). Ces trois contrôles agissent sur le tableau, pas sur le périmètre des données ; les filtres (Family, Type, Product, Period, Granularity) restent seuls dans la barre.
- **Effet** : filtres toujours sur une ligne à 1440 px, actions toujours au même endroit.
- **Risque** : moyen pour la variante « ligne d'outils » (JS qui référence les ids : les ids ne changent pas, seul l'emplacement DOM). Faible pour la variante CSS seule.

#### R10. Notes de bas de page : repliées par défaut (dashboard)
- **Où** : `.note` (classe réutilisée sous chaque tableau).
- **Problème** : `01_journeys.png`, `04_conversions.png`, `09_insights_subscriber_base.png` : 4 à 7 lignes de 12 px, en un seul paragraphe, sous chaque page. Personne ne les lit à chaque visite et elles repoussent la fin de page. Cohérent avec la préférence « mise en page sobre » et avec le fonctionnement déjà en place pour « What Google, Yahoo and Microsoft require » (`<details>`).
- **Spécification** : conserver le texte intégral, mais le rendre repliable :
  ```html
  <details class="note"><summary>How to read this page</summary><p>…texte actuel…</p></details>
  ```
  ```css
  details.note{padding-left:22px}
  details.note>summary{cursor:pointer;list-style:none;font-weight:600}
  details.note>summary::-webkit-details-marker{display:none}
  details.note>summary::after{content:' ▾'}details.note[open]>summary::after{content:' ▴'}
  details.note>p{margin:6px 0 0}
  ```
  Garder dépliées par défaut uniquement les notes d'avertissement (donnée manquante, période incomplète).
- **Effet** : -60 à -110 px de hauteur par page ; l'icône « i » devient le déclencheur.
- **Risque** : moyen-faible : certains tests ou lecteurs d'écran pourraient chercher `.note` comme `<p>` ; le contenu reste accessible. À valider par le métier : les définitions (Delivered, CTOR…) sont-elles lues ? Sinon, ne replier que les parties « sources et limites ».

#### R11. Police : retirer le nom inexistant ou la charger légalement (les deux pages)
- **Où** : `--font:'Belfius21',Helvetica,Arial,sans-serif` ; `Chart.defaults.font.family` non défini.
- **Problème** : voir E1. Le rendu actuel dépend du poste (Arial sous Windows, Helvetica sous macOS, Liberation Sans sous Linux) et le canvas Chart.js (Helvetica Neue par défaut) peut différer du texte HTML.
- **Spécification** (sans dépendance externe) :
  ```css
  --font:system-ui,-apple-system,"Segoe UI",Roboto,"Helvetica Neue","Noto Sans","Liberation Sans",Arial,sans-serif;  /* pile du corps de texte du site de la marque, relevée */
  ```
  et dans `drawCharts` : `Chart.defaults.font.family = getComputedStyle(document.body).fontFamily;`.
  Ne **pas** ajouter de `@font-face` pointant vers `belfiusdirect.be/dist/fonts/…` sans accord (police sous licence, hotlink, CORS non vérifié) : à valider par le métier.
- **Effet** : rendu identique au texte courant du site ; Segoe UI sous Windows (poste probable des collègues).
- **Risque** : moyen : largeurs de texte légèrement différentes, donc largeurs de colonnes et retours à la ligne des onglets (9 onglets, 1440 px : vérifier qu'ils tiennent encore sur une ligne avec badges + engrenage, et à 1024 px).

#### R12. Boutons secondaires en mode sombre et boutons « See » (dashboard)
- **Où** : `.btn2{border:2px solid var(--pink-mid)}`, `.chip`, `.attn` (boutons « See »), boutons de la liste Needs attention.
- **Problème** :
  - sombre (`24_highlights_dark_mode.png`) : `--pink-mid` `#f6c4d6` en contour sur fond `#18212b` = 10,7:1 : contours roses très lumineux, plus forts que le bouton principal.
  - clair (`00_highlights.png`) : 6 boutons pilule en contour sur la page (« All journeys », 3 × « See », « All alerts », « All recommendations ») : bruit visuel ; le même composant sert à la fois d'action de page et de lien de ligne.
  - Contour clair mesuré 1,52:1 sur blanc : correct car le texte rouge (5,77:1) porte la lisibilité, mais le contour est décoratif.
- **Spécification** :
  ```css
  :root{--btn-brd:var(--pink-mid)}
  @media (prefers-color-scheme:dark){:root{--btn-brd:color-mix(in srgb,var(--acc) 50%,var(--card))}}
  .btn2{border-color:var(--btn-brd)}
  /* lien de ligne (bouton « See » dans .attn et .reco .go) */
  .attn .btn2,.reco .go.btn2{border-color:transparent;padding:6px 10px;margin:0;background:none}
  .attn .btn2::after,.reco .go.btn2::after{content:' →'}
  .attn .btn2:hover,.reco .go.btn2:hover{background:var(--pink-bg);border-color:transparent}
  ```
  (le focus visible violet reste inchangé).
- **Effet** : mode sombre moins agressif ; la page garde 2 à 3 boutons visibles au lieu de 6 ; distinction action de page / lien de ligne.
- **Risque** : faible à moyen : `color-mix` demande un navigateur de 2023 ou plus (compatible avec l'hypothèse ES2022 posée pour le JS ; si un poste est plus ancien, le contour disparaît : prévoir la valeur de repli `#7a4458` juste avant).

#### R13. Liseré gauche des recommandations (dashboard)
- **Où** : `.reco{border-left:6px solid var(--mute)}`, `.reco.high/.medium/.info`.
- **Problème** : `13_recommendations.png` : un `border-left` épais sur un coin arrondi de 16 px dessine un croissant effilé en haut et en bas.
- **Spécification** :
  ```css
  .reco{position:relative;overflow:hidden;border-left:0;--sev:var(--mute)}
  .reco::before{content:"";position:absolute;inset:0 auto 0 0;width:5px;background:var(--sev)}
  .reco.high{--sev:var(--err-text)}.reco.medium{--sev:#d98a00}.reco.info{--sev:#2a7fb8}
  .reco{padding-left:22px}
  ```
- **Effet** : barre droite, coupée proprement par l'arrondi.
- **Risque** : faible (padding gauche à ajuster : 20 px actuels, la barre en prend 5). La sévérité reste doublée par le texte de la pastille.

#### R14. Carte de Belgique : lisibilité des étiquettes et classe basse en sombre (dashboard, Insights > Geography)
- **Où** : `.plabel`, `ramp(x)` (ligne 1638), construction des `<text>` (ligne ~1675).
- **Problème** :
  - `11_insights_geography_provinces.png` : sur les provinces rouge foncé (Hainaut, Liège, Brabant flamand), l'étiquette noire est lisible seulement grâce à son halo blanc de 3 px, bruité ; « Brussels 6 522 » déborde sur le Brabant wallon.
  - `16_dark_mode_geography.png` : la classe la plus basse (`[58,36,48]` = `#3a2430`) se confond avec la carte (`#18212b`), mesuré ~1,1:1 : le Brabant wallon ressemble à un trou.
- **Spécification** :
  - Étiquette : choisir la couleur selon la luminance du remplissage. Pseudo-code : `const t = x>=.55 ? '#fff' : 'var(--fg)'` (clair) ; en sombre, remplissage rose clair (x ≥ .55) → texte `#101820`. Halo : `stroke:rgba(0,0,0,.35)` quand texte blanc, `stroke:var(--card)` sinon ; `stroke-width:2.5px`. (Le seuil exact se règle en rendu.)
  - Rampe sombre : `a = [84,48,64]` (`#543040`) au lieu de `[58,36,48]`, et garder le contour `.prov{stroke:var(--mute)}` ; en prime, légende (`.cls i`) inchangée car elle appelle déjà `ramp()`.
  - Bruxelles : option, déplacer l'étiquette de ~18 px vers le haut-gauche (offset spécifique id) ; à valider visuellement.
- **Effet** : carte lisible sans halo épais ; la classe basse reste visible.
- **Risque** : moyen (JS de dessin SVG), mais isolé dans `viewGeo`.

#### R15. Ombres alignées sur le site (dashboard)
- **Où** : `--shadow`, `--shadow-tile`.
- **Problème** : voir E3. `0 5px 5px rgba(0,0,0,.10)` sur 8 cartes KPI + `0 0 18px` sur filtres/tableaux = deux profondeurs différentes, plus lourdes que la marque.
- **Spécification** : clair `--shadow:0 .5rem 1rem rgba(29,41,72,.08); --shadow-tile:0 .125rem .25rem rgba(29,41,72,.10)`. Sombre inchangé (`rgba(0,0,0,.4)`).
- **Effet** : même profondeur sur tous les blocs, plus proche de la marque.
- **Risque** : très faible, purement visuel. Le même changement vaut pour l'admin (`--shadow`).

#### R16. Mobile dashboard : compacité (dashboard)
- **Où** : `@media (max-width:768px)`, `.cards.tiered .card.pri b`, `.charts .card{height:260px}`, `.subnav`, `#filtBar`.
- **Problème** : `rv/out/m_journeys.png` (390 px) : il faut défiler ~5 écrans avant le tableau (4 grandes cartes, 5 petites, 3 graphiques de 260 px empilés). `26_mobile_filters_panel.png` : les listes ont des largeurs différentes (Family large, Campaign type moyen, Product court…) et se terminent au milieu de la ligne. `29_mobile_sender_rating.png` : les 5 puces d'Insights occupent 3 lignes.
- **Spécification** :
  ```css
  @media (max-width:480px){
    .cards.tiered .card.pri b{font-size:1.6rem}
    .cards.tiered .card.pri{padding:12px 14px}
    .charts .card{height:210px}
    #filtBar label{flex:1 1 calc(50% - 6px)}
    #filtBar select,#filtBar input{width:100%;max-width:none;min-width:0}
    #filtBar #lJ,#filtBar label.wide{flex-basis:100%}      /* Period et Search en pleine largeur */
    #filtBar .acts{width:100%;justify-content:space-between}
    .subnav{flex-wrap:nowrap;overflow-x:auto;scrollbar-width:none;padding-bottom:4px}
    .subnav .chip{flex:none}
    .tabs{-webkit-mask-image:linear-gradient(to right,#000 calc(100% - 28px),transparent);mask-image:linear-gradient(to right,#000 calc(100% - 28px),transparent)}
  }
  ```
  (Le dernier bloc donne un repère de défilement sur la barre d'onglets ; l'onglet actif doit être ramené dans la vue : `document.getElementById('tab-'+id).scrollIntoView({inline:'center',block:'nearest'})` dans `selectTab` : à vérifier s'il existe déjà.)
- **Effet** : le tableau apparaît ~2 écrans plus tôt ; filtres alignés en grille.
- **Risque** : faible à moyen. Re-capturer 390 px (Highlights, Journeys filtres ouverts, Insights).

#### R17. Highlights : placer « Needs attention » avant le tableau, et ne pas étirer les cartes (dashboard)
- **Où** : vue `#v-hl` (blocs `#tHl`, `.two`, `.attn`).
- **Problème** : `00_highlights.png` : la question quotidienne « Est-ce qu'il y a un problème ? » est traitée sous le tableau des 4 campagnes ; la carte Volume alerts (1 entrée) reste étirée à la hauteur de Recommendations (130 px de vide).
- **Spécification** : (à valider par le métier) ordre : Dates → KPI → **Needs attention** → tableau des campagnes. CSS : `.two{align-items:start}`.
- **Effet** : l'écran répond d'abord à « ça va ? » puis donne le détail.
- **Risque** : faible techniquement (ordre DOM), mais c'est un choix éditorial : validation métier.

#### R18. Admin : bouton Save en deux états (admin)
- **Où** : `settingRow()` ; `.srow .sa button` ; formulaires « Add » (secondaires).
- **Problème** : `18b_admin_settings_box_open.png` : 8 boutons « Save » pleins rouges identiques, y compris pour des réglages non modifiés et vides (« Default: 500 »). Rien n'indique ce qui est modifié ; la page crie.
- **Spécification** : Save en style secondaire (`.sec`) tant que la valeur n'a pas changé ; passe au style primaire avec une pastille « unsaved » quand elle change :
  ```css
  .srow .sa button.save{font-size:.8rem;padding:0 14px;border-radius:20px;background:var(--card);color:var(--tx-red);border-color:var(--pink-mid)}
  .srow.dirty .sa button.save{background:var(--red);color:#fff;border-color:var(--red);font-size:.85rem;padding:0 24px}
  ```
  JS : `input` event sur le champ → `row.classList.toggle('dirty', input.value !== initial)`. Même logique pour les clés d'accès (Save + Generate).
- **Effet** : un seul bouton rouge visible = ce qu'il faut enregistrer ; la page redevient sobre.
- **Risque** : moyen-faible : un peu de JS ; contrôler que la touche Entrée et les tests existants (`test_admin_ui.js`) trouvent toujours un bouton `Save`.

#### R19. Admin : bandeaux roses des boîtes repliables (admin)
- **Où** : `.grp>summary{background:var(--pink-bg)}`, `.grp>summary::before{content:"\25B8"}`.
- **Problème** : `18_admin_settings.png` : 3 à 4 bandeaux roses empilés ; le rose sert aussi aux pastilles et au survol : plus rien n'est « actif ». Le triangle `►` est lourd et ne ressemble ni au chevron des listes ni à celui du dashboard.
- **Spécification** :
  ```css
  .grp>summary{background:transparent;padding:12px 16px}
  .grp>summary:hover{background:var(--pink-bg)}
  .grp[open]>summary{background:var(--pink-bg)}
  .grp>summary::before{content:"";width:7px;height:7px;border:solid var(--tx-red);border-width:0 2px 2px 0;transform:rotate(-45deg);margin-right:12px;display:inline-block;transition:transform .15s}
  .grp[open]>summary::before{transform:rotate(45deg)}
  ```
  Toutes les boîtes restent repliées par défaut (préférence maintenue).
- **Effet** : liste de boîtes grise/blanche, rose uniquement sur la boîte ouverte ; chevron cohérent avec les `<select>`.
- **Risque** : très faible.

#### R20. En-tête : réduire la hauteur sur ordinateur (dashboard et admin)
- **Où** : `header{padding:16px 24px 0}`, `h1`, `.sub`, `.tabrow{margin-top:14px}`.
- **Problème** : l'en-tête occupe 124 px sur 900 px de haut (14 %) et ne reste pas à l'écran ; en défilant dans un tableau, on perd les onglets.
- **Spécification** : option A (sobre) : `.tabrow{margin-top:8px}` et h1 `1.15rem` : gain de 8 à 10 px (marginal). Option B : rendre la ligne d'onglets collante (`.tabrow{position:sticky;top:0;z-index:20;background:var(--red)}` en déplaçant `.tabrow` hors de `header` ou en rendant `header` collant avec `position:sticky;top:-62px` pour que le titre sorte et que les onglets restent) ; à valider.
- **Effet** : navigation toujours à portée sans consommer d'espace.
- **Risque** : moyen pour l'option B (le menu « View » et la liste de journeys sont positionnés en absolu : tester `z-index` 25/30 vs 20). Je recommande de ne faire que A, B reste facultatif.

### 3.3 FACULTATIF / À VALIDER PAR LE MÉTIER

#### R21. Rouge de marque = couleur de données par défaut (dashboard)
- **Où** : `PAL_L[0]='#c30045'` (Sends, CTR, Open %, etc.) alors que le rouge signale « mauvais » dans les flèches Δ, les pastilles Fix et les alertes.
- **Problème** : un graphique entièrement rouge (`01_journeys`) se lit comme un problème. Les séries sont distinguées en plus par la forme/pointillé (déjà fait), donc l'accessibilité est correcte ; c'est la sémantique qui est ambiguë.
- **Spécification** (si accepté) : série 1 = bleu nuit de la marque `#1d2948` (relevé), série 2 = rouge marque `#c30045`, série 3 = `#2a7fb8`, série 4 = `#4b9b30`, série 5 = `#ad0cdf` ; en sombre `#9fb3c8` / `#ff7da3` / `#6cb8ee` / `#7fd36a` / `#d28bff`. Les séries « référence » (seuils critiques) gardent le rouge/ambre.
- **Effet** : le rouge redevient réservé aux écarts négatifs et aux seuils.
- **Risque** : visuel fort (identité des graphiques) : validation métier obligatoire.

#### R22. « Clicks and bounces » mélange trois dénominateurs (dashboard)
- **Où** : `byMonthCharts()`, graphique 3.
- **Problème** : CTR, CTOR et Bounce % sur la même échelle : le CTOR (clics/ouvertures ≈ 18 %) écrase le Bounce (≈ 2 %). Pas de nouvelle donnée à demander : présentation seulement.
- **Spécification** : renommer en « Click rates and bounce rate by month » et placer Bounce % sur l'axe droit (`s.right:true`, `axisR:'Bounce %'`) pour qu'il ait sa propre échelle ; ou scinder en 2 graphiques si la place le permet.
- **Effet** : le rebond (indicateur de santé d'envoi) devient lisible.
- **Risque** : faible à moyen (double axe : `s.right` supporté par `drawCharts`, mais le tooltip R1 devra être contrôlé).

#### R23. Format des dates (dashboard)
- **Où** : sous-titre d'en-tête « Data as of 02/12/2026 10:00 UTC+1 · months in CET/CEST » (format jj/mm/aaaa) ; tableaux et bandeaux de période en ISO (`2026-11-02 → 2026-12-01`, `Last send 2026-12-01`, mois `2026-11`).
- **Problème** : deux formats dans la même page. Les mois en `2026-11` sont lisibles pour une équipe data, moins pour des collègues marketing.
- **Spécification** : à valider : soit tout en ISO (y compris l'en-tête), soit jj/mm/aaaa dans l'interface et ISO dans l'export CSV. Si jj/mm/aaaa : fonction `fd = s => s.slice(8,10)+'/'+s.slice(5,7)+'/'+s.slice(0,4)` appliquée aux affichages (le tri et les exports gardent l'ISO).
- **Effet** : un seul format de date visible.
- **Risque** : moyen (tri des colonnes de date ; ne changer que l'affichage).

#### R24. Admin : noms de journeys en monospace coupés en plein mot (admin)
- **Où** : `#jnBox` colonne Journey (`.mono`, `word-break`).
- **Problème** : `23_admin_journey_names.png` : « OKM_SCE2_VEH_MileageRenewal_ongoing » est coupé en « MileageRenewal / _ongoing » et « MileageScenari / o2_ongoing ».
- **Spécification** : `#jnBox td.mono{overflow-wrap:anywhere;word-break:normal;font-size:.8rem}` plus `th:nth-child(2){width:36%}` pour donner plus de largeur à cette colonne ; césure possible après `_` (`overflow-wrap:anywhere` n'ajoute pas de césure après `_` : insérer `<wbr>` après chaque `_` à la génération : `esc(name).replace(/_/g,'_<wbr>')`).
- **Effet** : noms lisibles, coupés après un tiret bas.
- **Risque** : très faible.

#### R25. Admin : cases de la matrice de droits plus faciles à cliquer (admin)
- **Où** : `#tPerm input{width:18px}`, `#tPerm th.c,td.c{width:90px}`.
- **Problème** : `30_admin_access_management.png` : cases de 18 px, sans zone de clic autour ; la colonne Admin, grisée et cochée, est lue comme « désactivée » alors qu'elle signifie « hérité ». Pas de `scope="col"` sur les `<th>`.
- **Spécification** : `#tPerm input{width:22px;height:22px}` ; cellule entière cliquable : envelopper l'input dans un `<label class="cell">` avec `.cell{display:flex;justify-content:center;padding:10px 0;cursor:pointer}` (l'`aria-label` existant reste valable) ; ajouter `scope="col"` aux `<th>` ; légende sous le tableau : « Greyed = inherited from the role on the left » (texte déjà présent dans le paragraphe d'introduction ; le répéter sous le tableau est optionnel).
- **Effet** : manipulation plus sûre ; sémantique de tableau correcte.
- **Risque** : faible.

#### R26. Admin mobile : panneau collé à l'en-tête (admin)
- **Où** : `@media (max-width:760px){main{padding:0 14px 70px}}`.
- **Problème** : `rv/out/am_ip.png` : la carte démarre à 0 px sous les onglets, sans respiration ; les onglets coupés (« Friendly label ») n'ont pas de repère de défilement.
- **Spécification** : `main{padding:14px 14px 70px}` et même masque de fondu que R16 sur `.tabs`.
- **Effet** : lecture moins serrée.
- **Risque** : très faible.

#### R27. Page « Access denied » : aligner sur la marque (les deux pages)
- **Où** : bloc `<style>` final des deux fichiers (`body{font:15px system-ui…}`).
- **Problème** : `22_access_denied.png` : police et couleurs génériques, sans repère de marque ni action ; le message technique (« Diagnostic: entries=2 ») est affiché au visiteur.
- **Spécification** : (visuel seulement) filet rouge `border-top:4px solid #c30045` sur la carte, titre `#101820`, `code` conservé ; masquer le diagnostic derrière `<details><summary>Technical details</summary>…</details>`. Ne pas toucher au texte serveur (hors périmètre).
- **Effet** : page cohérente avec les deux autres.
- **Risque** : très faible (page statique). À confirmer : le diagnostic doit-il rester visible pour l'administrateur ?

#### R28. En-tête de tableau et tailles de texte (dashboard)
- **Où** : `th`, `.note`, `.dl`, `.card span`, `.top small`.
- **Problème** : les `rem` suivent la racine (16 px) et non le `body` de 14 px : th = 12 px, `.note` 12 px, `.dl` 11,5 px, `.card span` 12 px, `.top small` 11,5 px. Les textes secondaires sont à 11,5-12 px sur des cartes de 14 px : limite pour la lecture quotidienne.
- **Spécification** : plancher à 12 px : `.dl,.top small,.top .rl,.top li small{font-size:.75rem}` et `.note{font-size:.78rem}` ; corps de tableau inchangé (14 px).
- **Effet** : lisibilité des libellés secondaires.
- **Risque** : faible (lignes un peu plus hautes).

#### R29. Ce qui manque en accessibilité (à signaler, non régressé)
- Tableaux sans `<caption>` (0 dans le dashboard) : ajouter `aria-label`/`<caption class="sr">` aux `<table>` (`tbl`, `tHl`, `tCmp`…).
- Graphiques : `role="img"` + `aria-label` complet présent (bien) ; pas d'alternative tableau pour la carte de Belgique (le tableau des provinces joue ce rôle : bien).
- Admin : `th` de la matrice sans `scope="col"`, pas de `<caption>`.
- `.err{color:#ffd6e1}` (rose très clair sur fond clair ?) : cette classe n'est utilisée que sur fond rouge ; vérifier qu'aucun cas n'apparaît sur fond blanc.
- Cible tactile : bouton d'expansion `.tg` 28 px, boutons « See » ~40 px de haut : conformes WCAG 2.2 AA (24 px) mais sous 44 px sur mobile ; sur ≤480 px, `.tg{width:36px;height:36px}`.

#### R30. États vides, chargement, erreur : harmoniser (dashboard)
- **Où** : `.msg` (« Loading… », « No data… »), `#errBox`, `.warn`.
- **Problème** : trois présentations différentes : texte gris centré dans une cellule de tableau (`.msg`), carte à contour rouge avec bouton (`#errBox`), pastille rose repliable (`.warn`). Les messages « Loading links… » apparaissent dans la cellule d'un tableau avec en-têtes vides (`14_alerts.png` : tableau avec 9 en-têtes et un message).
- **Spécification** : composant unique `.state` : `padding:28px 16px;text-align:center;color:var(--mute)` avec icône 20 px (SVG inline `currentColor`) pour vide/chargement/erreur ; pour l'erreur : `border:2px solid var(--err-text);border-radius:16px` + bouton Retry `.btn2`. Remplacer les en-têtes d'un tableau vide par rien (masquer `thead` quand `tbody` ne contient que `.msg` : `table:has(td.msg) thead{display:none}`).
- **Effet** : états reconnaissables, pas de tableau fantôme.
- **Risque** : moyen-faible (`:has()` : navigateurs modernes ; repli : laisser les en-têtes).

---

## 4. Les 10 changements à appliquer en premier

Ordre d'exécution (du plus net au plus structurant). Tous respectent : un seul fichier HTML par page, aucune dépendance nouvelle, nombres belges et %.

1. **R1 – Infobulles Chart.js** : dans `drawCharts`, `plugins.tooltip.callbacks.label = c => ' '+c.dataset.label+' : '+((v=>v==null?'–':fmt(v))(c.parsed[d.horizontal?'x':'y']))`.
2. **R2 – Carte vide sur Conversions** : en fin de `drawCharts`, `const e=document.getElementById('c2b'); if(e) e.closest('.card').hidden = !ids.includes('c2b');`.
3. **R6 – Admin mobile** : supprimer `th:nth-child(2),td:nth-child(2){display:none}` (admin_template.html l. 528), ajouter `overflow-x:auto` autour des tableaux et `.inl{flex-wrap:wrap}` ≤ 760 px.
4. **R5 – Alignement** : admin `header>*{max-width:952px}` ; dashboard `header>*{max-width:1452px}`.
5. **R3 – Lignes enfants** : `--sub-bg:#f6f7f8` (sombre `#1f2a36`) sur `tr.child td` et `.wrap tr.child td:first-child` ; survol enfant = `--pink-bg`.
6. **R4 – Sombre** : `PAL_D[1]='#9fb3c8'` ; `.card .sp polyline{stroke:var(--acc)}` et `.card .sp circle{fill:var(--acc)}`.
7. **R7 – Survol** : `.card:hover{transform:none;border-color:transparent}` ; `.card[data-go]:hover{transform:scale(1.015);border-color:var(--red)}` ; désactiver le `scale` sous `prefers-reduced-motion`.
8. **R8 – Légendes et barres** : `legend.display = d.sets.length>1`, `boxWidth:10, boxHeight:10, pointStyleWidth:10`, `maxBarThickness:56` pour les barres.
9. **R18 – Save en deux états (admin)** : bouton Save secondaire par défaut, primaire (rouge plein) seulement quand le champ est modifié (`.srow.dirty`).
10. **R10 – Notes repliables** : transformer les `.note` longues (≥ 3 lignes) en `<details class="note"><summary>How to read this page</summary>…</details>`, fermé par défaut ; garder ouvertes les notes d'avertissement.

À planifier ensuite (hors des 10) : R9 (filtres), R12 (boutons), R13 (liseré), R14 (carte), R15 (ombres), R16 (mobile), R11 (police), R19 (boîtes admin). À valider avec le métier : R11 (police de marque), R17 (ordre Highlights), R21 (couleurs de données), R22, R23.

## 5. Notes de mise en œuvre pour `sfmc-cloudpage-front`
- Après chaque lot, régénérer les captures (`shots_all.js`, `shots_extra.js`, `shots_admin2.js`) en clair **et** en sombre, et à 390 px pour les lots R6, R16, R26. Ne pas oublier de reporter dans `admin_template.html` puis de relancer `build_admin.py` pour la page admin.
- Chaque changement de couleur s'accompagne d'un nouveau contrôle de contraste (script Python de calcul utilisé pour ce rapport : formule WCAG, seuils 4,5:1 texte, 3:1 éléments graphiques).
- Aucune de ces recommandations n'ajoute de donnée, de requête ou de dépendance. R11 et R12 ne dépendent que de CSS et de `getComputedStyle`.
