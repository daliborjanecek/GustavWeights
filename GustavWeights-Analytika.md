# Gustav Weights – Analytika (TelemetryDeck)

Stejné řešení jako v Gustav Timeru (sekce 13 jeho dokumentace). SDK `TelemetryDeck/SwiftSDK` (2.11+, produkt `TelemetryDeck`) se inicializuje v `GustavWeightsApp.init()` přes `Analytics.initialize()`. Všechny signály jdou přes `Analytics` (`Managers/Analytics.swift`): názvy jsou v `AnalyticsSignal`, parametry skládají čisté funkce (`weightAddedParameters`, `personalRecordOutcome`, `countBucket`, `daysSinceBucket` …).

**App ID:** `798D51BF-…` (`Analytics.appID`), organizace `cz.daliborjanecek`.

**Soukromí:** názvy cviků (píše je uživatel) a zapsané hodnoty (váhy, opakování, časy) se nikdy neposílají. Posílá se jen tvar deníku (jednotka, směr, počty ve skupinách) a volby v aplikaci.

**Skupiny počtů** (`countBucket`): `0`, `1`, `2-5`, `6-10`, `11-25`, `26-50`, `51-100`, `100+`.
**Dny od posledního zápisu** (`daysSinceBucket`, kalendářní dny): `first`, `0`, `1-3`, `4-7`, `8-14`, `15-30`, `31-90`, `90+`.

**Výchozí parametry** u každého signálu (`config.defaultParameters`): `exercise_count` – počet cviků na hlavní obrazovce (drží ho `ContentView`).

## Zápis

| Signál | Kdy | Parametry |
|---|---|---|
| `weight.added` | Uložení hodnoty v alertu ADD WEIGHT / REPS / TIME | `unit` (`kg` / `lb` / `reps` / `s`), `higher_is_better`, `pr` (`first` = první zápis, `new` = nový rekord, `tied` = vyrovnaný, `none`), `entry_count` (skupina, včetně nového), `days_since_last` (skupina), `reps` (`off` = cvik opakování nezapisuje, `logged` = vyplněná, `skipped` = pole nechané prázdné), `from` (`main` = tlačítko ADD … / pull to add na hlavní obrazovce, `detail` = tlačítko + v detailu). Navíc `TelemetryDeck.coreFeatureUsed("weight_added")` |
| `weight.edited` | Odchod z úpravy záznamu, pokud se něco změnilo | `unit`, `changed` – změněná pole spojená `+` v pořadí `value`, `reps`, `date` (např. `value`, `reps`, `value+date`) |
| `weight.deleted` | Smazání záznamu swipem v historii | `unit`, `deleted_count` (vždy `1`), `entry_count` (skupina, co zbylo) |
| `weight.moved` | Přesun záznamu na jiný cvik | `unit` (původního cviku), `same_unit` (`false` = cílový cvik má jinou jednotku, hodnota se nepřevádí), `from` (`history` = swipe v historii, `edit` = tlačítko v *Edit entry*) |

## Cviky

| Signál | Kdy | Parametry |
|---|---|---|
| `exercise.added` | Přidání cviku | `unit`, `higher_is_better`, `tracks_reps` (zapisuje opakování, jen u váhových jednotek), `at_limit` (`true` = dosažen limit 12 cviků) |
| `exercise.deleted` | Smazání cviku v detailu | `unit`, `higher_is_better`, `entry_count`, `training_days` (skupiny) |
| `exercise.reordered` | Jedno přetažení v *Reorder exercises* | – |
| `exercise.scrubbed` | Puštění prstu po přepínání cviků | `method` (`indicator` = tap / posun po pruhu nahoře, `hold` = podržení na kartách a posun) |

## Detail a nastavení

| Signál | Kdy | Parametry |
|---|---|---|
| `detail.opened` | Otevření detailu (tlačítko s grafem) | `unit`, `entry_count`, `training_days` |
| `chart.day_selected` | Tap na sloupec v grafu (ne zrušení výběru) | `training_days`, `scrollable` (víc než 7 dní) |
| `settings.changed` | Změna nastavení cviku | `setting` (`unit`, `higher_is_better`, `tracks_reps` – přepínač *Log reps*, `name` – hodnota `renamed`, posílá se jednou při odchodu z obrazovky, `one_rep_max_method` – metoda odhadu 1RM na obrazovce *One-rep max method*, hodnoty `brzycki`, `epley`, `lander`, `lombardi`, `mayhew`, `oConner`, `wathen`, `nscaTable`), `value`, `has_entries` |

## Import a export

| Signál | Kdy | Parametry |
|---|---|---|
| `log.exported` | Uložení do souboru (ne zrušení dialogu) | `scope` (`all` = celý deník, `one` = jen otevřený cvik), `format` (`csv`, `pdf`, `text`), `entry_count` (skupina, exportované záznamy) |
| `log.imported` | Potvrzení importu tlačítkem *Import* | `new_entries`, `new_exercises`, `duplicates` (záznamy, které už v aplikaci byly), `invalid_rows` (skupiny), `over_limit` (`true` = některé cviky se nevešly do limitu 12) |

Nové instalace a aktivní uživatele hlásí TelemetryDeck sám.

> Před vydáním: zásady ochrany soukromí (`docs/pp.html`), texty webu (`GustavWeights-Web-Texty.md` – „No tracking“, „collects no data“) a App Privacy v App Store Connect zatím tvrdí, že aplikace žádná data nesbírá. S TelemetryDeck je potřeba je upravit stejně jako u Gustav Timeru (Product Interaction, Device ID, nepropojené s identitou, bez trackingu). Sběr deklaruje privacy manifest SDK, Xcode ho připojí do reportu sám.
