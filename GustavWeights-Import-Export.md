# Gustav Weights – Import a export

Obrazovka **Import and export** se otevírá z detailu cviku (sekce *Exercise*). Exportovat jde celý deník (*Export all exercises*), nebo jen otevřený cvik (*Export only …*, název cviku je i v názvu souboru). Import vždy načte všechno, co v souboru je, bez ohledu na otevřený cvik.

Kód: `Managers/LogFile.swift` (zápis a čtení CSV), `Managers/LogImport.swift` (co ze souboru je nové), `Sheets/ImportExportView.swift` (obrazovka a uložení do SwiftData). První dva soubory nezávisí na SwiftUI ani SwiftData.

## Formáty exportu

| Formát | K čemu | Import zpět |
|---|---|---|
| CSV (výchozí) | Záloha, přenos na jiný iPhone, tabulky | ano |
| PDF | Čtení, tisk, poslání třeba trenérovi. A4, v USA Letter | ne |
| Text | Poznámky, zprávy | ne |

PDF a text mají stejný obsah (`Managers/LogReport.swift`): u každého cviku PR s datem, odhad 1RM (jen tam, kde ho ukazuje detail) a jeden řádek na tréninkový den od nejnovějšího, se všemi zápisy dne a značkou PR. PDF vzniká z HTML systémovým tiskovým rendererem (`Managers/LogPDF.swift`).

## Formát CSV

CSV v UTF-8, jeden řádek na záznam. Povinné sloupce: `exercise`, `date`, `value`, `unit`. Na pořadí sloupců nezáleží.

| Sloupec | Hodnoty |
|---|---|
| `exercise` | Název cviku |
| `date` | Export: `2026-12-20T11:10:28Z` (UTC, na sekundy). Import bere i místní `2026-12-20 12:10:28`, `2026-12-20 12:10` a `2026-12-20` |
| `value` | Číslo od 0 v jednotce cviku, import bere desetinnou tečku i čárku. Oddělovač tisíců nepoužívat: `1,000` je 1 |
| `unit` | `kg`, `lb`, `reps`, `s` |
| `reps` | Celé číslo od 1, nebo prázdné |
| `better` | `higher` (výchozí), `lower` |
| `log_reps` | `yes`, `no`. Bez hodnoty `yes`, pokud má některý záznam opakování |
| `one_rep_max_method` | `brzycki` (výchozí), `epley`, `lander`, `lombardi`, `mayhew`, `oConner`, `wathen`, `nscaTable` |

Cvik bez záznamů má jeden řádek s prázdným `date` a `value`. Nastavení cviku se bere z jeho prvního řádku. Import si poradí i se souborem uloženým z české verze Excelu (středníky, desetinné čárky), musí ale zůstat v UTF-8.

## Pravidla importu

- Import jen **přidává**. Nic nemaže ani nepřepisuje. Nejdřív ukáže, co přidá, a uloží to až po potvrzení.
- **Cviky** se párují podle názvu (bez ohledu na velikost písmen) a jednotky. Stejný název v jiné jednotce je jiný cvik, aby se nemíchaly kg a lb.
- **Záznam** se stejným datem (na sekundy), hodnotou i opakováními se přeskočí. Opakovaný import stejného souboru tak nic nepřidá. Záznam, který jsi mezitím v aplikaci upravil, se ale přidá znovu v původní podobě, smazaný také.
- **Nastavení** cviku, který už má záznamy, zůstane. Cvik bez záznamů (třeba výchozí Squat) převezme jednotku a nastavení ze souboru.
- **Pořadí** cviků se převezme ze souboru, jen když v aplikaci zatím není žádný záznam (obnova na novém iPhonu). Jinak jdou nové cviky na konec.
- **Limit 12 cviků** platí i tady. Cviky, které se nevejdou, obrazovka vypíše a vynechá.
- **Nečitelné řádky** se vynechají a obrazovka ukáže jejich čísla (záhlaví je řádek 1). Cvik se dvěma kartami stejného názvu i jednotky se na novém iPhonu spojí do jednoho.
