<div align="center">

# 🏛️ Pipeline Microsoft Fabric : qui paie quand une banque fait faillite ?

### La carte des fonds de garantie des dépôts de la zone euro, pays par pays

**Bruxelles · données réelles de l'Autorité bancaire européenne et de la BCE · Microsoft Fabric Data Factory**

![Microsoft Fabric](https://img.shields.io/badge/Microsoft%20Fabric-Data%20Factory-117865?style=for-the-badge)
![Sources](https://img.shields.io/badge/Sources-EBA%20%2B%20BCE-0B2545?style=for-the-badge)
![Donn%C3%A9es](https://img.shields.io/badge/Donn%C3%A9es-r%C3%A9elles-2BC08A?style=for-the-badge)
![Fonds](https://img.shields.io/badge/Fonds-21%20pays-FFCC40?style=for-the-badge)
![Feuilles](https://img.shields.io/badge/Feuilles%20Excel-21%20en%20parall%C3%A8le-0F9ED5?style=for-the-badge)
![Guide](https://img.shields.io/badge/Guide-7%20pages-F2A93B?style=for-the-badge)

<img src="docs/images/demo.gif" alt="Démonstration du pipeline PL_Bruxelles" width="100%">

</div>

---

## 📊 Aperçu

<img src="docs/images/couverture.png" alt="Qui paie quand une banque fait faillite ? Les 21 fonds de garantie de la zone euro" width="100%">

Si une banque fait faillite, chaque déposant est garanti jusqu'à **100 000 €**, partout dans l'Union européenne. Mais qui sort l'argent, et y en a-t-il assez ?

Quand une banque tombe, l'argent sort dans cet ordre :

1. **Le fonds de garantie des dépôts**, rempli d'avance par les banques, chaque année. Objectif européen : 0,8 % des dépôts couverts, soit **8 € pour 1 000 €** ;
2. **les autres banques**, par des contributions exceptionnelles ;
3. **les financements de secours** : emprunts, prêts entre fonds, et en dernier recours l'argent public.

Ce projet mesure le premier rempart. Le pipeline lit le classeur publié par l'**Autorité bancaire européenne** (une feuille par pays, découpées en parallèle) et les dépôts publiés par la **Banque centrale européenne**, calcule combien chaque fonds a en caisse pour 1 000 € à protéger, puis envoie la carte par courriel. Aucun fichier n'est saisi à la main.

---

## 🎯 Résultats clés

| Indicateur | Valeur, fin 2025 |
|---|---|
| Fonds de garantie couverts | **21**, un par pays de la zone euro |
| Argent dans les fonds | **66,4 Md€** (17,2 Md€ en 2015) |
| Dépôts couverts | **7 924 Md€** |
| Argent pour 1 000 € couverts | **8,39 €** (3,10 € en 2015) |
| Fonds le plus mince | **France : 5,06 €**, objectif fixé au plancher de 0,5 % |
| Fonds le plus épais | **Lettonie : 24,44 €** |
| Fonds sous l'objectif de 8 € | **France 5,06 € · Autriche 7,61 € · Irlande 7,96 €** |
| Part des dépôts privés couverte | **58,1 %** des dépôts des ménages et des entreprises |
| Lignes lues dans le classeur EBA | **1 102**, sur 21 feuilles |

<img src="docs/diagram/classement_fonds.svg" alt="Les 21 fonds de garantie de la zone euro, en euros pour 1 000 euros couverts, fin 2025" width="70%">

<img src="docs/diagram/dix_ans_de_fonds.svg" alt="Dix ans de fonds de garantie dans la zone euro, de 2015 à 2025" width="70%">

> **€ pour 1 000 €** = 1 000 × argent disponible dans le fonds ÷ dépôts couverts. Au-dessus de 8 €, le fonds atteint l'objectif européen.

---

## 💼 Impact métier

- **Une veille du filet de sécurité bancaire automatisée.** Le risk manager, le trésorier ou le superviseur reçoit la carte des 21 fonds dans sa boîte, classée du plus mince au plus épais, sans ouvrir un seul fichier.
- **Un classeur de 21 feuilles traité comme un seul fichier.** Une boucle parallèle découpe le classeur de l'EBA, sept feuilles à la fois : une seule copie remplace 21 copies écrites à la main.
- **Un garde-fou avant le calcul.** Le pipeline compte les fichiers produits et s'arrête en rouge s'il en manque un, au lieu d'envoyer un courriel faux.
- **Une seule liste de pays pour deux sources.** Le même paramètre tableau pilote la lecture de l'EBA et l'appel à la BCE, avec la traduction des codes pays (la Grèce s'écrit `EL` d'un côté, `GR` de l'autre).
- **Prêt pour la publication suivante.** L'EBA publie un nouveau fichier chaque année : on change l'adresse du classeur, le reste suit.

---

## 🧭 Synthèse

| Étape | Ce qui se passe |
|---|---|
| **Découper** | `Get EBA` rapporte le classeur dans le lakehouse ; `Each sheet` (ForEach, 7 en parallèle) lance `Sheet to CSV` sur chacune des 21 feuilles. |
| **Vérifier** | `Count sheets` (Obtenir les métadonnées) compte les fichiers ; `All sheets` (Condition Si) compare au tableau de pays, sinon `Stop sheets` (Échec) arrête tout. |
| **Recharger** | `Load DGS` relit tous les `*.csv` d'un coup, avec une colonne `src = $$FILEPATH` qui garde le nom de chaque fichier, donc le pays. |
| **Compléter** | `Get ECB`, lancée en même temps, charge les dépôts des ménages et des entreprises ; `Sync LH` attend les deux sources. |
| **Calculer** | La vue `dbo.v_dgs_map` calcule les euros pour 1 000 € par pays et par année ; `Who pays` (Script) écrit l'objet et le corps HTML. |
| **Envoyer** | `Mail Brussels` envoie le verdict par Office 365 Outlook. |

---

## ⚙️ Le pipeline

<img src="docs/images/pipeline_execution.png" alt="PL_Bruxelles après exécution : toutes les activités vertes" width="100%">

| # | Activité | Type dans Fabric | Rôle |
|---|---|---|---|
| 1 | `Get EBA` | Copier les données, HTTP, binaire | Rapporte le classeur de l'EBA dans `Files/eba/dgs.xlsx` |
| 2 | `Each sheet` | ForEach, nombre de lots 7 | Parcourt le tableau `countries` en parallèle |
| 3 | `Sheet to CSV` | Copier les données, Excel vers texte délimité | Écrit une feuille dans `Files/dgs/<pays>.csv` |
| 4 | `Count sheets` | Obtenir les métadonnées | Liste les éléments enfants du dossier `dgs` |
| 5 | `All sheets` · `Stop sheets` | Condition Si · Échec | 21 fichiers sur 21, sinon arrêt avec un message clair |
| 6 | `Load DGS` | Copier les données, caractère générique `*.csv` | Recharge tout dans la table `dgs_raw`, colonne `src` comprise |
| 7 | `Get ECB` | Copier les données, HTTP, CSV | Charge les dépôts privés dans `bsi_dep`, en parallèle |
| 8 | `Sync LH` | Actualiser le point de terminaison SQL | Attend les deux chargements, rend les tables lisibles |
| 9 | `Who pays` | Script | Rend une ligne : `subject` et `html` |
| 10 | `Mail Brussels` | E-mail Office 365 | Envoie le verdict |

### La première exécution

<img src="docs/images/premiere_execution.png" alt="Première exécution : la boucle, le garde-fou en Vrai, les deux chargements" width="100%">

### Les expressions clés

```
@pipeline().parameters.countries
@item()
@concat(item(), '.csv')
@equals(length(activity('Count sheets').output.childItems), length(pipeline().parameters.countries))
@concat('Feuilles CSV : ', string(length(activity('Count sheets').output.childItems)), ' sur ', string(length(pipeline().parameters.countries)))
@concat('BSI/M.', replace(join(pipeline().parameters.countries, '+'), 'EL', 'GR'), '.N.A.L20.A.1.U2.2250+2240.Z01.E?format=csvdata&detail=dataonly&startPeriod=2015-12&endPeriod=2025-12')
@activity('Who pays').output.resultSets[0].rows[0].subject
@{activity('Who pays').output.resultSets[0].rows[0].html}
```

Toutes les valeurs à coller, dans l'ordre du guide, sont dans [pipeline/expressions.txt](pipeline/expressions.txt).

### Le verdict reçu

<img src="docs/images/courriel_verdict.png" alt="Le courriel reçu : les 21 fonds de la zone euro" width="70%">

---

## 🔗 Lignage

```mermaid
flowchart LR
    EBA["EBA<br/>classeur, 1 feuille par pays"] -->|HTTP, binaire| GE["Get EBA"]
    GE --> X[("LH_Bruxelles<br/>Files/eba/dgs.xlsx")]
    X --> FE["Each sheet<br/>Sheet to CSV × 21"]
    FE --> CSV[("Files/dgs<br/>21 fichiers CSV")]
    CSV --> CS["Count sheets"]
    CS --> AS{"All sheets<br/>21 sur 21 ?"}
    AS -->|Faux| ST["Stop sheets<br/>Échec"]
    AS -->|Vrai| LD["Load DGS<br/>*.csv + src"]
    BCE["API BCE<br/>dépôts privés"] -->|HTTP, CSV| GB["Get ECB"]
    LD --> T[("dgs_raw · bsi_dep")]
    GB --> T
    T --> SY["Sync LH"]
    SY --> V[("WH_Bruxelles<br/>v_dgs_map")]
    V --> WP["Who pays<br/>Script"]
    WP --> MB["Mail Brussels<br/>Outlook"]
```

<img src="docs/images/lignage.png" alt="Vue Lignage de l'espace de travail Fabric" width="75%">

---

## 🏗️ Architecture

<img src="docs/diagram/architecture.svg" alt="Architecture du pipeline PL_Bruxelles" width="100%">

| Élément Fabric | Nom | Rôle |
|---|---|---|
| Espace de travail | `Fabric_Pipeline_21` | Contient tout le projet |
| Lakehouse | `LH_Bruxelles` | Classeur EBA, 21 fichiers CSV, tables `dgs_raw` et `bsi_dep` |
| Entrepôt | `WH_Bruxelles` | Vue `dbo.v_dgs_map` |
| Pipeline | `PL_Bruxelles` | Paramètre `countries` (tableau de 21 pays) et toutes les activités |

### La vue SQL

<img src="docs/images/vue_dgs_map.png" alt="dbo.v_dgs_map : 21 lignes pour 2025" width="85%">

[sql/v_dgs_map.sql](sql/v_dgs_map.sql) :

1. garde, dans chaque feuille, les lignes exprimées en euros (le motif `(_''000s)` accepte `€'000s` et écarte les monnaies nationales) ;
2. transforme les 11 colonnes d'années (2025 à 2015) en 11 lignes avec `CROSS APPLY VALUES` ;
3. additionne les fonds d'un même pays (l'Allemagne et l'Autriche en ont plusieurs) ;
4. tire le pays du nom de fichier : `SUBSTRING(src, LEN(src) - 5, 2)` transforme `dgs/FR.csv` en `FR` ;
5. joint les dépôts de la BCE en traduisant `GR` en `EL`.

| Colonne | Sens |
|---|---|
| `country`, `yr` | Le pays, l'année |
| `cov_m`, `afm_m`, `dep_m` | Dépôts couverts, argent du fonds, dépôts privés BCE, en M€ |
| `cov_bn`, `afm_bn`, `dep_bn` | Les mêmes, en Md€ |
| `per_1000` | Euros dans le fonds pour 1 000 € couverts |
| `covered_share` | Part des dépôts privés couverte par la garantie, en % |

### Vérifié dans l'entrepôt

<img src="docs/images/controle_sql.png" alt="Résultat de controle.sql : 21 feuilles, 1 102 lignes" width="85%">

[sql/controle.sql](sql/controle.sql) donne **21** feuilles et **1 102** lignes lues dans le classeur, puis les dépôts de la BCE de 2015-12 à 2025-12, la carte 2025 et l'évolution des fonds de 2015 à 2025.

---

## 🧰 Stack technique

| Domaine | Outils |
|---|---|
| Orchestration | Microsoft Fabric Data Factory : Copier les données (HTTP, binaire, Excel, caractère générique), ForEach parallèle, Obtenir les métadonnées, Condition Si, Échec, Actualiser le point de terminaison SQL, Script, E-mail Office 365 |
| Paramétrage | Paramètre de pipeline `countries` de type tableau, `@item()`, colonne supplémentaire `$$FILEPATH` |
| Expressions | `concat`, `equals`, `length`, `join`, `replace`, `string`, interpolation `@{…}` |
| Stockage | Lakehouse (fichiers et tables Delta), entrepôt Fabric |
| Calcul | T-SQL : vue avec CTE, `CROSS APPLY VALUES`, agrégation conditionnelle, `LIKE` avec caractère joker, `STRING_AGG ... WITHIN GROUP`, nom à trois parties |
| Restitution | Courriel HTML écrit par le SQL |
| Sources | Autorité bancaire européenne (classeur Excel), Banque centrale européenne (API SDMX, jeu BSI) |
| Secours | Notebook ([notebooks/NB_Bruxelles_planB.ipynb](notebooks/NB_Bruxelles_planB.ipynb)) si les colonnes supplémentaires manquent |

---

## 📁 Contenu du dépôt

```
fabric-pipeline-express-21/
├── README.md
├── pipeline/
│   └── expressions.txt              # toutes les valeurs et expressions à coller
├── sql/
│   ├── v_dgs_map.sql                # la vue : euros pour 1 000 €, pays par année
│   ├── who_pays.sql                 # le Script : objet et corps HTML du courriel
│   └── controle.sql                 # la vérification dans l'entrepôt
├── notebooks/
│   └── NB_Bruxelles_planB.ipynb     # plan B du rechargement des CSV
└── docs/
    ├── Pipeline_Fabric_Guide_21_public.pdf
    ├── diagram/
    │   ├── architecture.svg
    │   ├── classement_fonds.svg
    │   └── dix_ans_de_fonds.svg
    └── images/
        ├── demo.gif
        ├── couverture.png
        ├── premiere_execution.png
        ├── pipeline_execution.png
        ├── vue_dgs_map.png
        ├── courriel_verdict.png
        ├── controle_sql.png
        └── lignage.png
```

---

## 🚀 Refaire le projet

1. Ouvrez le guide pas à pas : [docs/Pipeline_Fabric_Guide_21_public.pdf](docs/Pipeline_Fabric_Guide_21_public.pdf), sept pages, environ 35 minutes.
2. Créez l'espace `Fabric_Pipeline_21`, le lakehouse `LH_Bruxelles` et l'entrepôt `WH_Bruxelles`.
3. Construisez `PL_Bruxelles` jusqu'à `Sync LH` avec les valeurs de [pipeline/expressions.txt](pipeline/expressions.txt), puis exécutez-le une première fois : les tables `dgs_raw` et `bsi_dep` apparaissent.
4. Dans `WH_Bruxelles`, exécutez [sql/v_dgs_map.sql](sql/v_dgs_map.sql), puis ajoutez `Who pays` avec [sql/who_pays.sql](sql/who_pays.sql) et `Mail Brussels`.
5. Lancez le pipeline, recevez le courriel, puis vérifiez avec [sql/controle.sql](sql/controle.sql).

> Pour chaque activité qui demande votre compte, créez une connexion neuve avec **+ Nouveau**, Compte d'organisation.

---

## ✅ Conclusion

Ce projet montre un pipeline qui traite un classeur entier comme une liste de fichiers : une boucle parallèle le découpe, un garde-fou vérifie que rien ne manque, une copie générique le recharge d'un coup en gardant le nom de chaque fichier. Le même paramètre tableau pilote deux sources officielles, une vue SQL fait le calcul, et le verdict arrive par courriel. Le tout sur les données réelles de l'Autorité bancaire européenne et de la Banque centrale européenne, pour les 21 pays de la zone euro et dix ans d'historique.

## 💡 Le mot de la fin

> Construire pour explorer. Explorer pour comprendre. Et apprendre en chemin.

---

## 👤 Auteur

**Abdoul Hamid Diallo** · Microsoft Data & AI Engineer

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Abdoul%20Hamid%20Diallo-0A66C2?style=flat-square)](https://www.linkedin.com/in/abdoul-hamid-diallo-fabric-data-engineer/)
[![GitHub](https://img.shields.io/badge/GitHub-abdoulhamiddiallo-181717?style=flat-square&logo=github)](https://github.com/abdoulhamiddiallo)

**Certifications Microsoft :** AI-102 Azure AI Engineer Associate · DP-100 Azure Data Scientist Associate · DP-600 Fabric Analytics Engineer Associate · DP-700 Fabric Data Engineer Associate · PL-300 Power BI Data Analyst Associate · AI-900 Azure AI Fundamentals · DP-900 Azure Data Fundamentals

<sub>Sources des données : Autorité bancaire européenne, Deposit Guarantee Schemes data, fichier public 2015-2025 (eba.europa.eu) ; Banque centrale européenne, ECB Data Portal, Balance Sheet Items, dépôts des ménages et des sociétés non financières (data-api.ecb.europa.eu). Données consultées le 3 décembre 2026.</sub>
