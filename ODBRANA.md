# Arena — priprema za odbranu

Ovaj list je moj spisak za odbranu. Brojevi linija važe za `Arena.html` kakav je u poslednjem commit-u (476 linija); ako se fajl menja, proveri ih ponovo sa `grep -n`. Ovo nije zvanični ključ odgovora: to je moje razumevanje sopstvenog koda, profesor ga nije proveravao.

Na odbrani se traži tri stvari: da objasnim kod, da odgovorim na teoriju i da uživo napravim izmenu. Zato su ovde tri dela.

---

## 1. Zahtev iz specifikacije → gde je u kodu

| Zahtev | Gde u kodu | Kako to pokazati |
|---|---|---|
| Sistem za korisnički interfejs | `komandeSaTastature (linija 110)` pretvara sirovo stanje tastera i miša (`sirovo (linija 107)`) u komande; `inputSystem (linija 132)` komande pretvara u brzinu igrača i novi metak. Osluškivači su u `pokreni (linija 436)`. | „Osluškivači samo upisuju u objekat `sirovo`; `komandeSaTastature` je čista funkcija koja od njega pravi komande, a `inputSystem` ne zna da li komande dolaze sa tastature ili od autopilota.” |
| Sistem za iscrtavanje | `renderSystem (linija 346)` | „To je jedini sistem koji ne vraća novi svet nego crta po platnu; sve boje i oblike čita iz teme, nema nijednog `if (tema === ...)`.” |
| Sopstveni sistem 1: AI protivnika | `brainSystem (linija 261)`; strategije `juri (linija 221)`, `kruzi (linija 228)`, `beziKadJeRanjen (linija 238)` | „Svaki entitet koji ima `Brain` dobija brzinu iz svoje strategije; sistem ne zna koji je tip protivnika.” |
| Autopilot (isti oblik komandi kao tastatura) | `komandeAutopilota (linija 300)`; nišan ispred mete u `trajanjeLeta (linija 314)` | „Autopilot ne puca tamo gde je protivnik nego tamo gde će biti: brzina mete puta vreme leta metka (rastojanje podeljeno sa 9, brzinom metka); bez toga metak uvek promaši protivnika koji kruži.” |
| Sopstveni sistem 2: kretanje | `movementSystem (linija 150)` | „Pozicija postaje pozicija plus brzina, a igrač i protivnici se ograničavaju na arenu.” |
| Sopstveni sistem 3: sudari | `collisionSystem (linija 173)` | „Prvo izračunam listu pogodaka, pa je `reduce`-om sabiram u štetu po entitetu i tek onda pravim nove entitete.” |
| Sopstveni sistem 4: čišćenje i poeni | `cleanupSystem (linija 208)` | „`filter` odvaja žive od mrtvih i isteklih, a `reduce` sabira poene za uklonjene protivnike.” |
| Sopstveni sistem 5: talasi | `waveSystem (linija 279)` | „Kad nema protivnika, pravi novi talas, a nasumičnost troši samo iz `svet.seme`.” |
| Kompozicija funkcija | `pipe (linija 72)`, `korak (linija 296)` | „`korak` je pet-šest sistema složenih u jednu funkciju: izlaz jednog je ulaz sledećeg.” |
| Imutabilnost | `naEntitetima (linija 75)`, `okvir (linija 324)`, istorija u `okvir (linija 329)`, kopija entiteta u `movementSystem (linija 155)` | „Nijedan objekat se ne menja u mestu: uvek pravim novi sa `{...}` ili `[...]`, zato mogu da čuvam stare svetove u istoriji i da ih vratim.” |
| Funkcije višeg reda | `pipe (linija 72)` i `naEntitetima (linija 75)` primaju funkcije i vraćaju funkcije; `beziKadJeRanjen (linija 238)` obmotava strategiju; `Brain (linija 62)` čuva funkciju u komponenti, a `brainSystem` je poziva (`strategija (linija 266)`); `oblik (linija 385)` je funkcija iz teme | „Strategija protivnika i oblik iz teme su funkcije koje se prosleđuju kao podatak, a `beziKadJeRanjen(juri)` od jedne strategije pravi novu.” |
| `map` | `naEntitetima (linija 75)` (koristi ga `movementSystem`), `azurirani (linija 190)` u `collisionSystem` | „`map` svaki entitet pretvara u novi entitet, a ceo svet ostaje nepromenjen.” |
| `filter` | `zivi (linija 212)` u `cleanupSystem` | „`filter` zadržava samo entitete kojima nije isteklo trajanje i koji imaju život.” |
| `reduce` | `pipe (linija 72)`; `steta (linija 188)` u `collisionSystem`; `zarada (linija 213)` u `cleanupSystem` | „`reduce` skuplja više vrednosti u jednu: listu pogodaka u štetu po entitetu, uklonjene protivnike u poene, listu funkcija u jednu funkciju.” |

Jedino nečisto: objekat `sirovo (linija 107)`, dve promenljive `let` u `pokreni (linija 436)` (`let stanje`, linija 437, i `let proslo`, linija 461), `requestAnimationFrame` i `renderSystem`. Sve ostalo su čiste funkcije.

---

## 2. Moguće izmene na odbrani

Opšte pravilo: ne menjam objekat u mestu, ne uvodim `let`, ne koristim `push`. Novi entitet ide kroz `createEntity`, a `id` dolazi iz `svet.sledeciId` koji se posle povećava.

### 2.1 Novi tip protivnika (npr. „brzi”)

Mesta (pet, redom po fajlu):
- strategija pored `kruzi` (iznad `TIPOVI (linija 245)`),
- red u `TIPOVI (linija 245)`,
- poeni u `POENI (linija 205)`,
- izbor tipa u `waveSystem (linija 286)`,
- boja u obe teme u `TEME (linija 339)` (bez nje se crta bojom prethodnog entiteta).

Koraci:
1. Napiši strategiju `(e, svet) => {dx, dy, puca}`; `dx` i `dy` su gotova brzina u px po frejmu.
2. Dodaj red u `TIPOVI`: poluprečnik `r`, život `hp`, `mozak`; za strelca još i `pauza`.
3. Dodaj poene u `POENI` (cleanupSystem čita `POENI[e.Enemy.tip]`, bez ovoga bi poeni bili `NaN`).
4. U `waveSystem` proširi uslov za `tip`.
5. Dodaj boju `brzi` u `neon` i `retro`.

```js
// 1. pored kruzi
const sprint = (e, svet) => {
  const igrac = svet.entiteti.find((x) => x.Player);
  const u = smer(e.Position.x, e.Position.y, igrac.Position.x, igrac.Position.y);
  return {dx: u.x * 3, dy: u.y * 3, puca: false};
};
// 2. u TIPOVI
brzi: {r: 10, hp: 1, mozak: sprint},
// 3. u POENI
brzi: 25
// 4. u waveSystem
const tip = a < 0.4 ? "juri" : a < 0.65 ? "kruzi" : a < 0.85 ? "plasljiv" : "brzi";
// 5. u TEME.neon i TEME.retro
brzi: "#33ff99"
```

Pažnja: promena pragova u koraku 4 menja koji protivnici nastaju iz istog semena. Testovi ne proveravaju tip protivnika, pa ostaju zeleni.

### 2.2 Brže ili jače oružje

Mesta:
- brzina paljbe: `Weapon (linija 98)` u `pocetniSvet`, prvi broj je pauza u frejmovima (10 frejmova = 6 metaka u sekundi),
- brzina i domet metka: `napraviMetak (linija 140)` u `inputSystem`, poslednja dva broja (`9` brzina, `70` trajanje u frejmovima),
- jačina: `steta: 1` u `collisionSystem (linija 180)`, za metke igrača.

Koraci:
1. Smanji pauzu za brže pucanje.
2. Povećaj brzinu/trajanje za brži ili dalji metak.
3. Povećaj `steta` za jači metak (protivnik `juri` ima 2 života, pa `steta: 2` ubija jednim metkom).

```js
// pocetniSvet: duplo brže pucanje
Health: Health(5), Weapon: Weapon(5), Player: Player(),
// inputSystem: brži i dalji metak
const metak = napraviMetak(svet.sledeciId, igrac, cilj, "igrac", 14, 90);
// collisionSystem: jači metak igrača
...metkiIgraca.flatMap((m) => protivnici.filter((p) => sudaraju(m, p)).map((p) => ({cilj: p.id, metak: m.id, steta: 2}))),
```

Za protivnike je isto: `pauza` u `TIPOVI (linija 247)` i `napraviMetak (linija 271)` u `brainSystem`.

### 2.3 Paket života (health pickup)

Ovo je najveća izmena; dira četiri mesta, ali svako je mali dodatak.

Mesta:
- nova komponenta uz ostale (iznad `createEntity (linija 69)`),
- stvaranje paketa u `waveSystem (linija 279)` (poslednja linija sistema),
- novi red u listi `pogoci` u `collisionSystem (linija 179)`, plus zaštita od preteranog života u `azurirani (linija 190)`,
- crtanje u `renderSystem (linija 346)`, inače je paket nevidljiv.

Kako radi bez novog mehanizma: paket je entitet sa `Position`, `Collider` i `Lifetime`. Pogodak sa negativnom štetom igraču uvećava život, a `metak: k.id` troši paket jer `collisionSystem` svakom potrošenom entitetu postavlja `Lifetime(0)`, pa ga `cleanupSystem` obriše. Paket nema `Velocity`, pa se ne pomera.

Koraci:
1. Dodaj komponentu `Pickup`.
2. U `waveSystem` napravi paket i dodaj ga u niz entiteta (id je `svet.sledeciId + broj novih`, a `sledeciId` raste za jedan više).
3. U `collisionSystem` izdvoj paket i dodaj red u `pogoci`.
4. U `azurirani` ograniči život na `max`.
5. U `renderSystem` nacrtaj paket.

```js
// 1. uz ostale komponente
const Pickup = () => ({});

// 2. waveSystem, umesto poslednjeg return-a
const paket = createEntity(svet.sledeciId + rezultat.novi.length, {
  Position: Position(SIRINA / 2, VISINA / 2), Collider: Collider(10), Lifetime: Lifetime(600), Pickup: Pickup(),
});
return {...svet, entiteti: [...svet.entiteti, ...rezultat.novi, paket], talas, seme: rezultat.seme, sledeciId: svet.sledeciId + rezultat.novi.length + 1};

// 3. collisionSystem: uz ostale filtere i u pogoci
const paketi = svet.entiteti.filter((e) => e.Pickup);
...paketi.flatMap((k) => igraci.filter((i) => sudaraju(k, i)).map((i) => ({cilj: i.id, metak: k.id, steta: -1}))),

// 4. azurirani
if (e.id in steta) return {...e, Health: Health(Math.min(e.Health.max, Math.max(0, e.Health.hp - steta[e.id])), e.Health.max)};

// 5. renderSystem, pored ostalih sa("...").forEach
sa("Pickup").forEach((e) => {
  boja(tema.igrac);
  tema.oblik(ctx, e.Position.x, e.Position.y, e.Collider.r);
});
```

Pažnja: igrač pri skupljanju paketa dobija i rafal čestica, jer čestice nastaju za svaki entitet u `steta`. To je prihvatljivo (izgleda kao efekat skupljanja). Test „talas: prvi talas ima 3 protivnika” proverava `sledeciId` i pao bi posle ove izmene; to je očekivano.

### 2.4 Poeni po tipu protivnika

Mesto: `POENI (linija 205)` (tabela) i `zarada (linija 213)` u `cleanupSystem` (računanje).

Koraci:
1. Promeni brojeve u `POENI`.
2. Za poene koji rastu sa talasom, pomnoži u `zarada`.

```js
// samo brojevi
const POENI = {juri: 10, kruzi: 50, plasljiv: 15};
// poeni rastu sa talasom (svet je parametar cleanupSystem)
const zarada = uklonjeni.filter((e) => e.Enemy).reduce((zbir, e) => zbir + POENI[e.Enemy.tip] * svet.talas, 0);
```

### 2.5 Duže premotavanje

Mesto: `ISTORIJA (linija 320)`, jedan broj. Koristi ga `okvir (linija 329)` u `.slice(-ISTORIJA)`.

Koraci:
1. Promeni broj frejmova (60 frejmova je jedna sekunda).

```js
const ISTORIJA = 1800;   // 30 sekundi
```

Memorija nije problem: istorija čuva reference na stare svetove, a nepromenjeni entiteti se dele između svetova (vidi deo 3). Premotavanje ide jedan frejm po koraku, pa 30 sekundi unazad traje 30 sekundi.

### 2.6 Treća tema ili druga boja

Mesta: `TEME (linija 339)` (nova tema ili boja), `sledecaTema (linija 334)` (prelazak na treću temu) i CSS klasa za traku iznad platna (po želji).

Koraci za drugu boju: promeni heksadecimalnu vrednost u `TEME.neon` ili `TEME.retro`, npr. `igrac`.

Koraci za treću temu:
1. Dodaj objekat u `TEME` sa svim ključevima (`pozadina`, `mreza`, `igrac`, `juri`, `kruzi`, `plasljiv`, `metak`, `cestice`, `sjaj`, `trag`, `oblik`); `oblik` je `krug` ili `kvadrat`.
2. Promeni `sledecaTema` da kruži kroz sva imena iz `TEME`.
3. Opciono dodaj CSS klasu istog imena kao tema (HTML traka je stilizovana klasom `neon` / `retro`).

```js
// 1. u TEME
ledeno: {pozadina: "#0a1a24", mreza: "#12303f", igrac: "#e8faff", juri: "#4fb7ff", kruzi: "#9be7ff", plasljiv: "#ffffff",
  metak: "#e8faff", cestice: ["#4fb7ff", "#ffffff"], sjaj: 10, trag: true, oblik: krug},

// 2. sledecaTema
const sledecaTema = (stanje) => {
  const imena = Object.keys(TEME);
  return {...stanje, tema: imena[(imena.indexOf(stanje.tema) + 1) % imena.length]};
};

// 3. u <style>
.ledeno{background:#0a1a24;border:1px solid #12303f}
```

Pažnja: test „prekidaci” očekuje da se posle dva pritiska na T vrati `neon`; sa tri teme to više ne važi, pa taj test treba prilagoditi (ne na odbrani, samo ako ponovo pokrećem testove).

### 2.7 Novi sistem (npr. trenje)

Mesta: nova funkcija iznad `korak (linija 296)` i jedno ime u `pipe` u `korak (linija 296)`.

Koraci:
1. Napiši sistem preko `naEntitetima`.
2. Dodaj ga u `pipe`, posle `movementSystem`.

```js
// trenje: čestice usporavaju
const frictionSystem = naEntitetima((e) => e.Particle ? {...e, Velocity: Velocity(e.Velocity.dx * 0.95, e.Velocity.dy * 0.95)} : e);

const korak = pipe(inputSystem, brainSystem, movementSystem, frictionSystem, collisionSystem, cleanupSystem, waveSystem, (svet) => ({...svet, frejm: svet.frejm + 1}));
```

Pažnja: trenje na igraču ili protivnicima ne bi imalo efekta, jer `inputSystem (linija 135)` i `brainSystem (linija 267)` svaki frejm iznova postavljaju njihovu brzinu. Trenje se vidi na entitetima kojima brzina traje: čestice i metci. Ako me traže trenje na igraču, moram da promenim `inputSystem` tako da komande dodaju ubrzanje umesto da postavljaju brzinu. Ako uslov bude `e.Bullet` umesto `e.Particle`, usporavaju metci.

---

## 3. Teorijska pitanja

**Zašto seme umesto `Math.random`?**
`Math.random` je nečista funkcija: svaki poziv vraća drugi broj, pa isti ulaz ne daje isti izlaz. Zato sistem koji je koristi ne može da se testira niti da se premota. Umesto toga svet nosi `seme`, a `sledeci (linija 78)` vraća par `[broj, novoSeme]`. Novo seme se vraća u svet, pa je „slučajnost” samo još jedan podatak i `waveSystem` ostaje čist. Isto seme daje isti talas, što testovi koriste, a premotavanje vraća i seme, pa posle premotavanja dolazi isti tok događaja.

**Zašto imutabilnost nije skupa?**
Spread `{...e, Position: ...}` kopira samo plitak omotač entiteta; sve komponente koje se ne menjaju ostaju isti objekti na koje pokazuju i stari i novi entitet. Isto važi za niz `entiteti`: `map` pravi novi niz, ali entiteti koje funkcija vrati nepromenjene (`return e`) su isti objekti. Zato 600 svetova u istoriji nisu 600 punih kopija nego mnogo referenci na delimično zajedničke objekte. Zauzvrat dobijam premotavanje (stari svet je netaknut), lako testiranje i sigurnost da sistem ne može greškom da pokvari tuđe podatke.

**Šta je ovde nečisto i zašto baš to?**
Nečisto je samo ono što mora da dodirne spoljni svet: objekat `sirovo` koji pune osluškivači (browser šalje događaje), `let stanje` i `let proslo` u `pokreni` (nešto mora da pamti trenutno stanje između frejmova), `requestAnimationFrame` (satni signal browsera) i `renderSystem` (crtanje je sporedni efekat po definiciji). Sva logika igre, od `okvir` do poslednjeg sistema, je čista i vraća nove vrednosti; nečista mesta su svedena na ivicu koja povezuje čistu logiku sa browserom.

**Zašto je strategija funkcija u komponenti?**
Komponenta `Brain (linija 62)` čuva funkciju `(protivnik, svet) => {dx, dy, puca}`, pa `brainSystem` samo poziva `e.Brain.strategija(e, svet)` i ne zna koji je tip protivnika. Novo ponašanje je nova funkcija, bez novog `if` u sistemu. Ponašanja se mogu i slagati: `beziKadJeRanjen(juri)` je funkcija višeg reda koja prima strategiju i vraća novu koja beži kad je protivnik ranjen, a inače radi isto što i `juri`. Funkcija kao podatak zamenjuje `switch` po tipu i nasleđivanje, kojih u funkcionalnom stilu nema.

**Šta je ECS i kako se slika na ovaj fajl?**
ECS (entity-component-system) deli igru na tri vrste stvari. Entitet je samo identifikator sa skupom komponenti: ovde običan objekat koji pravi `createEntity (linija 69)`, npr. `{id, Position, Velocity, Health, Player}`. Komponenta je čist podatak bez ponašanja, ovde fabrika kao `Position (linija 56)`; oznake poput `Player` i `Enemy` su prazni ili skoro prazni objekti koji služe samo za filtriranje. Sistem je funkcija koja obrađuje entitete koji imaju komponente koje su joj potrebne, ovde `svet => svet`, npr. `movementSystem (linija 150)` dira samo entitete sa `Position` i `Velocity`. Ponašanje nastaje kombinovanjem komponenti, ne nasleđivanjem: igrač i protivnik dele `Health` i `Collider`, pa ih `collisionSystem` obrađuje isto.

**Šta radi `pipe` i zašto `reduce`?**
`pipe (linija 72)` prima listu funkcija i vraća funkciju koja ih primenjuje redom sleva nadesno: izlaz jedne je ulaz sledeće. `reduce` je tu prirodan jer prolazi kroz listu i nosi akumuliranu vrednost: početna vrednost je ulaz `x`, a svaki korak primenjuje sledeću funkciju na ono što je do sada dobijeno. `korak (linija 296)` je zato isto što i `inputSystem` pa `brainSystem` pa dalje, napisano kao jedna kompozicija. Novi sistem se dodaje tako što se doda jedno ime u `pipe`.

**Zašto je `okvir` čist i šta se time dobija?**
`okvir (linija 324)` prima staro stanje i sirovi ulaz i vraća novo stanje; ne menja ništa i ne dodiruje browser (ulaz mu stiže kao argument). Zato se testira običnim pozivom i poređenjem rezultata, bez prozora i bez tastature: test sam sastavi `sirovo` i stanje. Zato je moguće i premotavanje: stari svet je i dalje čitav i netaknut, pa `okvir` samo uzme poslednji iz istorije kad je pritisnut R. Autopilot se uklapa na isti način: samo bira odakle dolaze komande, a `komandeAutopilota (linija 300)` je takođe čista (nišani ispred pokretne mete, pa test može da proveri tačku nišanjenja običnim pozivom).

**Zašto petlja radi tačno 60 koraka u sekundi, a ne jedan korak po frejmu?**
`requestAnimationFrame` zove petlju onoliko puta koliko monitor osvežava sliku: 60, 120 ili 144 puta u sekundi. Kad bi se po pozivu radio jedan korak, igra bi na brzom monitoru bila dvostruko brža. Zato `petlja (linija 462)` iz vremena `sada` računa koliko je koraka dospelo (`TRAJANJE_KORAKA (linija 321)` = 1000/60 ms) i pravi ih `while` petljom, pa tek onda crta. Posle duže pauze (drugi tab, više od 250 ms) vreme se resetuje da igra ne bi nadoknađivala stotine koraka. Posledica je da se brojevi u igri (pauza oružja, trajanje metka, 600 frejmova istorije) uvek mere u koracima pri 60 u sekundi, na svakom računaru isto.

**Zašto testovi traže http i kako se pokreću?**
`test.html` učitava `Arena.html` preko `fetch`, a browser ne dozvoljava `fetch` za fajlove sa `file://` adrese (bezbednosno ograničenje), pa stranica mora da se otvori preko lokalnog servera. Iz korena arhive (`Sve`) pokrenem `python -m http.server 8765`, pa u browseru otvorim `http://localhost:8765/funkcionalno%20programiranjee/FP/Projekat/test.html`. Stranica ispisuje `SVE PROLAZI (60)` ili spisak testova koji padaju. Testovi postavljaju `window.TESTIRANJE = true`, zato `Arena.html` ne pokreće igru (`if (!window.TESTIRANJE) pokreni();`, poslednja linija skripte), nego samo definiše funkcije.

---

## Poznata ograničenja

- Ovo je moj projekat i nijedan odgovor u ovom dokumentu nije zvaničan ključ; proveri ga sa profesorovim primerom (`Vezbe9(FlappyBird).html`) ako se nešto ne slaže.
- Igra uvek počinje od semena 1 (`pokreni (linija 436)`: `pocetnoStanje(1)`), pa je prvi talas uvek isti. Nova igra posle kraja uzima seme poslednjeg sveta uvećano za 1 (`novaIgra (linija 335)`); to seme se menja tokom igre jer ga troše talasi i čestice, pa druga igra nije „seme 2”, ali je i dalje određena tokom prve.
- Jedan metak koji istovremeno preklapa dva protivnika šteti obojici: `collisionSystem (linija 180)` pravi po jedan pogodak za svakog preklopljenog protivnika, a metak se troši jednom.
- Protivnici nastaju na ivici arene (`waveSystem (linija 287)`: izbor ivice), pa se mogu pojaviti blizu igrača ako je i on uz ivicu; `movementSystem` ih odmah drži unutar arene.

---

## Objava (tek posle odbrane, uz izričito odobrenje)

Ništa od ovoga se ne radi pre odbrane i bez mog izričitog odobrenja. Ovde je samo uputstvo.

1. Otvori repo portfolija (lokalnu kopiju).
2. Kopiraj `Arena.html` iz ovog foldera u repo portfolija kao `public/arena/index.html`.
3. Ne objavljuju se: `test.html`, `mockup-izgled.html`, snimci ekrana (`snimak-neon.jpg`, `snimak-retro.jpg`) i svi `.md` fajlovi (`ODBRANA.md`, `DIZAJN.md`, `PLAN.md`).
4. Proveri da link `← Projekti` u dnu stranice (`href="/"`) vodi na početnu stranu portfolija.
5. Tek tada, na izričit zahtev, commit i objava u repou portfolija.
