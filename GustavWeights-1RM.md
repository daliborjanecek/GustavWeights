# Gustav Weights – PR, odhad 1RM a doporučené váhy

Jak aplikace počítá osobní rekord, odhad maxima na jedno opakování (1RM) a váhu pro daný počet opakování, jaké metody nabízí a z jakých zdrojů vychází. V aplikaci je totéž (anglicky) na obrazovce **One-rep max method**. Otevírá se z detailu cviku (sekce *Working weight* → *Method*) a z *Exercise settings* (sekce *One-rep max*).

Kód: `Models/OneRepMax.swift` (výpočty), `Models/OneRepMaxSources.swift` (názvy, vzorce, vysvětlení, zdroje), `Sheets/OneRepMaxMethodView.swift` (obrazovka).

## Tři různá čísla

1. **PR (osobní rekord)** je nejtěžší váha, kterou jsi u cviku opravdu zapsal (`Exercise.personalRecord`). U cviků „lower is better“ je to nejnižší hodnota. Opakování v něm nehrají roli: 110 kg × 1 i 110 kg × 5 je PR 110 kg. Odznak PR v historii a „NEW PR!“ se řídí jen tímhle číslem.
2. **Odhad 1RM** je nejvíc, co bys zvedl jednou. Počítá se z každého záznamu s váhou a opakováními zvolenou metodou a platí nejlepší výsledek (`Exercise.bestOneRepMaxEntry`, `estimatedOneRepMax`). Jedno opakování (nebo nevyplněná opakování) se bere jako váha sama, takže odhad nikdy není pod PR. Naopak ho může přesáhnout: 100 kg × 8 je podle Brzyckiho 124 kg, víc než PR 110 kg × 1.
3. **Doporučená váha pro N opakování** = odhad 1RM × podíl, který metoda dává pro N opakování (`OneRepMaxMethod.fraction(reps:)`). Je to nejvíc, co bys měl zvládnout na N opakování do selhání. Slider *Working weight* jde opačně: z procenta 1RM ukáže váhu a přibližný počet opakování (`reps(atFraction:)` vybere počet, jehož podíl je procentu nejblíž). Pokud je váha lehčí, než metoda pokrývá, ukáže „20+“ (u tabulky NSCA „15+“).

Odhad 1RM a slider se ukazují jen u váhových cviků se zapnutým *Log reps*, kde je vyšší výsledek lepší (`showsOneRepMax`).

## Metoda pro každý cvik zvlášť

Každý cvik má vlastní metodu (`Exercise.oneRepMaxMethodRawValue`, volitelný `String`). Výchozí je **Brzycki**, jediný vzorec, který aplikace používala dřív. Existující cviky dostanou při migraci `nil`, takže počítají stejně jako dřív. Metoda mění odhad 1RM v grafu (čára i „EST. 1RM“), slider, tabulku vah a text pod sliderem. PR se nemění. Změna se posílá jako `settings.changed` se `setting = one_rep_max_method` (viz `GustavWeights-Analytika.md`).

## Metody

w = váha, r = opakování. U všech metod platí: 1 opakování = váha sama. Nad 20 opakování (u tabulky NSCA nad 15) se počítá jako 20 (15).

| Metoda | Vzorec | Typ |
|---|---|---|
| Brzycki (výchozí) | 1RM = w × 36 ÷ (37 − r) | přímka |
| Epley | 1RM = w × (1 + r ÷ 30) | přímka |
| Lander | 1RM = 100 × w ÷ (101,3 − 2,67123 × r) | přímka |
| Lombardi | 1RM = w × r^0,10 | mocnina |
| Mayhew et al. | 1RM = 100 × w ÷ (52,2 + 41,9 × e^(−0,055 × r)) | exponenciála |
| O'Conner et al. | 1RM = w × (1 + 0,025 × r) | přímka |
| Wathen | 1RM = 100 × w ÷ (48,8 + 53,8 × e^(−0,075 × r)) | exponenciála |
| Tabulka NSCA | 1RM = w ÷ % z tabulky | tabulka |

### Kolik % 1RM zvedneš na r opakování

Spočítané stejnými vzorci jako v aplikaci. Nižší procento = vyšší odhad 1RM ze stejné série.

| r | 1 | 2 | 3 | 5 | 8 | 10 | 12 | 15 | 20 |
|---|---|---|---|---|---|---|---|---|---|
| Brzycki | 100 | 97,2 | 94,4 | 88,9 | 80,6 | 75,0 | 69,4 | 61,1 | 47,2 |
| Epley | 100 | 93,8 | 90,9 | 85,7 | 78,9 | 75,0 | 71,4 | 66,7 | 60,0 |
| Lander | 100 | 96,0 | 93,3 | 87,9 | 79,9 | 74,6 | 69,2 | 61,2 | 47,9 |
| Lombardi | 100 | 93,3 | 89,6 | 85,1 | 81,2 | 79,4 | 78,0 | 76,3 | 74,1 |
| Mayhew | 100 | 89,7 | 87,7 | 84,0 | 79,2 | 76,4 | 73,9 | 70,6 | 66,1 |
| O'Conner | 100 | 95,2 | 93,0 | 88,9 | 83,3 | 80,0 | 76,9 | 72,7 | 66,7 |
| Wathen | 100 | 95,1 | 91,8 | 85,8 | 78,3 | 74,2 | 70,7 | 66,3 | 60,8 |
| NSCA | 100 | 95 | 93 | 87 | 80 | 75 | 67 | 65 | 65 |

Co z toho plyne:

- **Brzycki a Lander** jsou skoro totožné přímky (do 10 opakování se liší asi o 1 procentní bod). Nad 10 opakování odhad rychle roste: na 20 opakování je váha jen 47 % maxima.
- **Epley** dává na 10 opakování přesně totéž co Brzycki, pod 10 vyšší maximum, nad 10 nižší.
- **Mayhew** dává pro 2–5 opakování nejvyšší maximum ze všech (2 opakování = 90 %), těžká dvojka tak může vypadat jako velký skok.
- **Lombardi** se zplošťuje: pro 2–3 opakování patří k nejvyšším odhadům, nad 10 opakování dává nejnižší (na 20 opakování pořád 74 %).
- **O'Conner** je nejopatrnější přímka: od zhruba 5 do 10 opakování dává nejnižší nebo skoro nejnižší odhady. Hodí se, když série v deníku nejsou úplně do selhání.
- **Wathen** je blízko Epleymu a zůstává rozumný až do 20 opakování.
- **Tabulka NSCA** není vzorec. 13 a 14 opakování aplikace dopočítává přímkou mezi 12 a 15, víc než 15 bere jako 15.

## Zdroje metod

- **Brzycki M.** Strength testing – predicting a one-rep max from reps-to-fatigue. *Journal of Physical Education, Recreation & Dance*. 1993;64(1):88–90. Vzorec jako bezpečnější náhrada testu skutečného maxima: zvedni lehčí váhu do únavy a maximum dopočítej. Doporučuje série nejvýš do 10 opakování.
- **Epley B.** Poundage chart. In: *Boyd Epley Workout*. Lincoln, NE: Body Enterprises; 1985. Trenérská tabulka silového programu University of Nebraska. Vzorec se rozšířil praxí, ne ze studie.
- **Lander J.** Maximums based on reps. *NSCA Journal*. 1985;6(6):60–61. Krátký praktický článek s tabulkou a lineárním vzorcem, v procentech skoro shodný s Brzyckim.
- **Lombardi VP.** *Beginning Weight Training*. Dubuque, IA: W. C. Brown; 1989. Učebnice pro začátečníky, mocninný vzorec.
- **Mayhew JL, Ball TE, Arnold MD, Bowen JC.** Relative muscular endurance performance as a predictor of bench press strength in college men and women. *Journal of Applied Sport Science Research*. 1992;6(4):200–206. Studenti a studentky testovali maximum na bench pressu a série do selhání s lehčí váhou. Exponenciální vzorec je proložený těmito daty a platí pro bench press.
- **O'Conner B, Simmons J, O'Shea P.** *Weight Training Today*. St. Paul, MN: West Publishing; 1989. Učebnice, lineární vzorec s 2,5 % na opakování (Epley má 3,3 %).
- **Wathen D.** Load assignment. In: Baechle TR, ed. *Essentials of Strength Training and Conditioning*. Champaign, IL: Human Kinetics; 1994:435–446. Kapitola učebnice NSCA o volbě tréninkové zátěže.
- **Baechle TR, Earle RW, eds.** *Essentials of Strength Training and Conditioning*. 3. vyd. Human Kinetics; 2008. Tabulka % 1RM a počtu opakování, ze které vychází metoda *NSCA table*.

## Studie, které metody porovnávají

- **LeSuer DA, McCormick JH, Mayhew JL, Wasserstein RL, Arnold MD.** The accuracy of prediction equations for estimating 1-RM performance in the bench press, squat, and deadlift. *Journal of Strength and Conditioning Research*. 1997;11(4):211–213. 67 netrénovaných studentů (40 mužů, 27 žen), bench press, dřep a mrtvý tah, sedm vzorců (Brzycki, Epley, Lander, Lombardi, Mayhew, O'Conner, Wathen). Všechny korelovaly se skutečným maximem vysoko (r > 0,95), ale přesnost se lišila. U bench pressu byly nejblíž Mayhew a Wathen, u dřepu Wathen a u mrtvého tahu všechny vzorce maximum podhodnotily. **Závěr pro aplikaci:** žádný vzorec není nejlepší pro všechny cviky, proto má každý cvik vlastní metodu.
- **Reynolds JM, Gordon TJ, Robergs RA.** Prediction of one repetition maximum strength from multiple repetition maximum testing and anthropometry. *Journal of Strength and Conditioning Research*. 2006;20(3):584–592. 70 lidí (18–69 let) zvedalo maximum na 1, 5, 10 a 20 opakování na chest pressu a leg pressu. Nejlépe maximum předpověděla pětka, 10 a 20 opakování hůř. Autoři doporučují odhadovat z nejvýš 10 opakování. **Pro aplikaci:** nejvíc věř odhadu z těžších sérií.
- **Nuzzo JL, Pinto MD, Nosaka K, Steele J.** Maximal number of repetitions at percentages of the one repetition maximum: a meta-regression and moderator analysis of sex, age, training status, and exercise. *Sports Medicine*. 2024;54:303–321. Metaregrese 269 studií se 7289 lidmi. Pohlaví, věk ani trénovanost vztah opakování a % 1RM skoro nemění, cvik ano: bench press a leg press mají vlastní tabulky. Mezi lidmi je ale velký rozptyl, který žádná tabulka ani vzorec neukazuje. **Pro aplikaci:** doporučené váhy jsou výchozí bod, ne přesná čísla.

## Jiné přístupy (v aplikaci nejsou)

Potřebují víc než váhu a opakování, proto je aplikace nenabízí. Na obrazovce jsou jen pro úplnost.

- **Opakování v rezervě (RIR / RPE).** Zourdos MC, Klemp A, Dolan C, et al. Novel resistance training–specific rating of perceived exertion scale measuring repetitions in reserve. *Journal of Strength and Conditioning Research*. 2016;30(1):267–275. Místo série do selhání odhadneš, kolik opakování ti zbylo (RPE 10 = nic, RPE 8 = dvě), a podle toho upravíš zátěž. Opravuje vzorce u sérií, které nejdou do selhání. V aplikaci by to znamenalo další číslo u každého zápisu.
- **Rychlost činky (velocity based training).** González-Badillo JJ, Sánchez-Medina L. Movement velocity as a measure of loading intensity in resistance training. *International Journal of Sports Medicine*. 2010;31(5):347–352. Čím blíž maximu, tím pomaleji se činka pohybuje, a to skoro lineárně. Z rychlosti jednoho opakování se tak dá určit % maxima bez série do selhání. Potřebuje senzor nebo kameru.

## Omezení

- Všechny metody předpokládají sérii **do selhání**. Pokud jsi skončil s opakováními v rezervě, odhad vyjde nižší než skutečné maximum.
- Nad 10 opakování jsou odhady hrubé (Brzycki, Reynolds et al.).
- Mrtvý tah všechny vzorce podhodnocují (LeSuer et al.).
- Citace jsou sestavené z dostupných sekundárních zdrojů. Plné texty starších knih a článků (Epley 1985, Lombardi 1989, O'Conner 1989, Wathen 1994) nebyly k dispozici. Před vydáním je dobré ročníky a stránky ověřit v originálech.
