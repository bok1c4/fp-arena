# Arena — priprema za odbranu

Ovaj list je moj spisak za odbranu. Brojevi linija važe za `Arena.html` kakav je u poslednjem commit-u (520 linija); ako se fajl menja, proveri ih ponovo sa `grep -n`. Ovo nije zvanični ključ odgovora: to je moje razumevanje sopstvenog koda, profesor ga nije proveravao.

Na odbrani se traži tri stvari: da objasnim kod, da odgovorim na teoriju i da uživo napravim izmenu. Zato su ovde tri dela, a posle njih još kontrole sa uputstvom kako pokazati autopilota i prolaz red po red kroz najteža mesta.

---

## 1. Zahtev iz specifikacije → gde je u kodu

| Zahtev | Gde u kodu | Kako to pokazati |
|---|---|---|
| Sistem za korisnički interfejs | `komandeSaTastature (linija 114)` pretvara sirovo stanje tastera i miša (`sirovo (linija 112)`) u komande; `inputSystem (linija 136)` komande pretvara u brzinu igrača i novi metak. Osluškivači su u `pokreni (linija 473)`; tasteri uz Ctrl, Meta ili Alt se ignorišu (to su prečice browsera), a kad miš javi da nijedno dugme nije pritisnuto, `misDole` se gasi (dugme je pušteno van prozora). Puca samo levo dugme miša (`d.button === 0`), a tasteri + i − se prepoznaju po ukucanom znaku (`d.key`) i po fizičkom tasteru (`d.code`), jer je na srpskom rasporedu „−” na drugom fizičkom tasteru. | „Osluškivači samo upisuju u objekat `sirovo`; `komandeSaTastature` je čista funkcija koja od njega pravi komande, a `inputSystem` ne zna da li komande dolaze sa tastature ili od autopilota.” |
| Sistem za iscrtavanje | `renderSystem (linija 377)` | „To je jedini sistem koji ne vraća novi svet nego crta po platnu; sve boje i oblike čita iz teme, nema nijednog `if (tema === ...)`. Tekstove interfejsa uzima iz `JEZICI` na isti način, pa nema ni `if` po imenu jezika.” |
| Podaci umesto `if`-ova: teme i jezici | `TEME (linija 370)`, `JEZICI (linija 357)`, `sledecaTema (linija 350)`, `sledeciJezik (linija 351)`; jedan red u `renderSystem` upisuje sve tekstove (linija 468) | „Teme i jezici su obični objekti sa istim poljima; `renderSystem` samo čita `TEME[stanje.tema]` i `JEZICI[stanje.jezik]`. Elementi stranice koji nose tekst imaju `data-tekst="ključ"`, a jedna linija ih sve popuni: `querySelectorAll("[data-tekst]").forEach(...)`. Jezik je u stanju ljuske, ne u svetu, pa ga premotavanje ne dira.” |
| Sopstveni sistem 1: AI protivnika | `brainSystem (linija 263)`; strategije `juri (linija 222)`, `kruzi (linija 229)`, `beziKadJeRanjen (linija 240)` | „Svaki entitet koji ima `Brain` dobija brzinu iz svoje strategije; sistem ne zna koji je tip protivnika.” |
| Autopilot (isti oblik komandi kao tastatura) | `komandeAutopilota (linija 312)`; nišan ispred mete u `trajanjeLeta (linija 327)` | „Autopilot ne puca tamo gde je protivnik nego tamo gde će biti: brzina mete puta vreme leta metka (rastojanje podeljeno sa `BRZINA_METKA (linija 59)`, brzinom metka); bez toga metak često promaši protivnika koji kruži, pa autopilot zapne u talasu sa strelcem. Predviđena tačka se ograničava na arenu (`ogranici`, kao u `movementSystem`), da meta uz zid ne dobije nišan van arene.” |
| Sopstveni sistem 2: kretanje | `movementSystem (linija 153)` | „Pozicija postaje pozicija plus brzina, a igrač i protivnici se ograničavaju na arenu.” |
| Sopstveni sistem 3: sudari | `collisionSystem (linija 175)` | „Prvo izračunam listu pogodaka, pa je `reduce`-om sabiram u štetu po entitetu i tek onda pravim nove entitete.” |
| Sopstveni sistem 4: čišćenje i poeni | `cleanupSystem (linija 209)` | „`filter` odvaja žive od mrtvih i isteklih, a `reduce` sabira poene za uklonjene protivnike.” |
| Sopstveni sistem 5: talasi | `waveSystem (linija 287)` | „Kad nema protivnika, pravi novi talas, a nasumičnost troši samo iz `svet.seme`. Protivnik nastaje na ivici arene, najmanje 150 px (`RAZMAK_TALASA`) od igrača: ako bi izašao bliže, uzima se simetrična tačka kroz centar arene, koja je opet na ivici.” |
| Kompozicija funkcija | `pipe (linija 77)`, `korak (linija 308)` | „`korak` je šest sistema složenih u jednu funkciju: izlaz jednog je ulaz sledećeg.” |
| Imutabilnost | `naEntitetima (linija 79)`, `okvir (linija 339)`, istorija u `okvir (linija 345)`, kopija entiteta u `movementSystem (linija 158)` | „Nijedan objekat se ne menja u mestu: uvek pravim novi sa `{...}` ili `[...]`, zato mogu da čuvam stare svetove u istoriji i da ih vratim.” |
| Funkcije višeg reda | `pipe (linija 77)` i `naEntitetima (linija 79)` primaju funkcije i vraćaju funkcije; `beziKadJeRanjen (linija 240)` obmotava strategiju; `Brain (linija 68)` čuva funkciju u komponenti, a `brainSystem` je poziva (`strategija (linija 278)`); `oblik (linija 417)` je funkcija iz teme | „Strategija protivnika i oblik iz teme su funkcije koje se prosleđuju kao podatak, a `beziKadJeRanjen(juri)` od jedne strategije pravi novu.” |
| `map` | `naEntitetima (linija 79)` (koristi ga `movementSystem`), `azurirani (linija 192)` u `collisionSystem` | „`map` svaki entitet pretvara u novi entitet, a ceo svet ostaje nepromenjen.” |
| `filter` | `zivi (linija 213)` u `cleanupSystem` | „`filter` zadržava samo entitete kojima nije isteklo trajanje i koji imaju život.” |
| `reduce` | `pipe (linija 77)`; `steta (linija 190)` u `collisionSystem`; `zarada (linija 214)` u `cleanupSystem` | „`reduce` skuplja više vrednosti u jednu: listu pogodaka u štetu po entitetu, uklonjene protivnike u poene, listu funkcija u jednu funkciju.” |

Jedino nečisto: objekat `sirovo (linija 112)`, dve promenljive `let` u `pokreni (linija 473)` (`let stanje`, linija 474, i `let proslo`, linija 505), `requestAnimationFrame`, `renderSystem` i čitanje jezika pregledača (`navigator.language`, linija 475, jednom pri pokretanju: srpski za `sr`, `hr` i `bs`, inače engleski). Sve ostalo su čiste funkcije. Jedini poziv sata (`Date.now`) je u liniji 474: `pokreni` ga čita tačno jednom, da izabere početno seme, osim ako adresa nosi seme (`Arena.html#4821`). Adresa treba da nosi ceo broj od 1 do 999999; ako ne nosi broj (`#abc`, `#Infinity`, `#0`, prazna adresa), uzima se sat. Neispravan broj se svodi na dozvoljeni opseg formulom `Math.abs(Math.floor(...)) % 1000000` (`#-5` je seme 5, `#1.5` je 1), jer bi negativno ili preveliko seme pokvarilo `promesaj` i `waveSystem`. Granica 999999 drži proizvod u `promesaj` tačnim.

---

## 2. Moguće izmene na odbrani

Opšte pravilo: ne menjam objekat u mestu, ne uvodim `let`, ne koristim `push`. Novi entitet ide kroz `createEntity`, a `id` dolazi iz `svet.sledeciId` koji se posle povećava.

### 2.1 Novi tip protivnika (npr. „brzi”)

Mesta (pet, redom po fajlu):
- poeni u `POENI (linija 207)`,
- strategija pored `kruzi (linija 229)` (iznad `TIPOVI (linija 247)`),
- red u `TIPOVI (linija 247)`,
- izbor tipa u `waveSystem (linija 295)`,
- boja u obe teme u `TEME (linija 370)` (bez nje se crta bojom prethodnog entiteta).

Koraci:
1. Dodaj poene u `POENI` (`cleanupSystem` čita `POENI[e.Enemy.tip] || 0`: tip bez reda u `POENI` ne kvari rezultat, ali vredi 0 poena).
2. Napiši strategiju `(e, svet) => {dx, dy, puca}`; `dx` i `dy` su gotova brzina u px po frejmu.
3. Dodaj red u `TIPOVI`: poluprečnik `r`, život `hp`, `mozak`; za strelca još i `pauza`. Prethodni red (`plasljiv`) već ima zarez na kraju.
4. U `waveSystem` proširi uslov za `tip`.
5. Dodaj boju `brzi` u `neon` i `retro`: ide u prvi red objekta, posle `plasljiv`, sa zarezom.

```js
// 1. POENI, ceo red (dodat je brzi na kraju)
const POENI = {juri: 10, kruzi: 20, plasljiv: 15, brzi: 25};
// 2. pored kruzi
const sprint = (e, svet) => {
  const igrac = svet.entiteti.find((x) => x.Player);
  const u = smer(e.Position.x, e.Position.y, igrac.Position.x, igrac.Position.y);
  return {dx: u.x * 3, dy: u.y * 3, puca: false};
};
// 3. u TIPOVI, ispod plasljiv
brzi: {r: 10, hp: 1, mozak: sprint},
// 4. u waveSystem
const tip = a < 0.4 ? "juri" : a < 0.65 ? "kruzi" : a < 0.85 ? "plasljiv" : "brzi";
// 5. prvi red u TEME.neon, pa prvi red u TEME.retro
neon: {pozadina: "#0b0d1a", mreza: "#1a2046", igrac: "#33e1ff", juri: "#ff4f6d", kruzi: "#ffb13b", plasljiv: "#b06bff", brzi: "#33ff99",
retro: {pozadina: "#0a120a", mreza: "#102410", igrac: "#c8ffc8", juri: "#6dff6d", kruzi: "#ffd84f", plasljiv: "#3fa63f", brzi: "#33ff99",
```

Pažnja: promena pragova u koraku 4 menja koji protivnici nastaju iz istog semena, pa testovi koji računaju na određeni tip mogu da padnu. Sa pragovima iz primera pada „talas: novi strelci ne pucaju odmah” (prvi talas semena 1 više nema strelca; u testu promeniti seme). Dva autopilot testa u `okvir` („autopilot igra sam 600 frejmova i osvaja poene”, „autopilot završava prvi talas”) zavise od toga koji se tipovi pojave, pa i oni mogu da padnu; to nije greška u igri nego u izabranom semenu.

### 2.2 Brže ili jače oružje

Mesta:
- brzina paljbe: `Weapon (linija 103)` u `pocetniSvet`, prvi broj je pauza u frejmovima (10 frejmova = 6 metaka u sekundi),
- brzina metka: konstanta `BRZINA_METKA (linija 59)` na vrhu fajla; to je jedno mesto, čitaju je i `inputSystem` i autopilot (nišan ispred mete), pa se ništa drugo ne menja,
- domet metka: `napraviMetak (linija 144)` u `inputSystem`, poslednji broj (`70` trajanje u frejmovima),
- jačina: `steta: 1` u `collisionSystem (linija 182)`, za metke igrača.

Koraci:
1. Smanji pauzu za brže pucanje.
2. Povećaj `BRZINA_METKA` za brži metak, a trajanje za dalji.
3. Povećaj `steta` za jači metak (protivnik `juri` ima 2 života, pa `steta: 2` ubija jednim metkom).

```js
// pocetniSvet: duplo brže pucanje
Health: Health(5), Weapon: Weapon(5), Player: Player(),
// vrh fajla: brži metak (važi i za autopilota)
const BRZINA_METKA = 14;
// inputSystem: dalji metak
const metak = napraviMetak(svet.sledeciId, igrac, cilj, "igrac", BRZINA_METKA, 90);
// collisionSystem: jači metak igrača
...metkiIgraca.flatMap((m) => protivnici.filter((p) => sudaraju(m, p)).map((p) => ({cilj: p.id, metak: m.id, steta: 2}))),
```

Za protivnike je isto: `pauza` u `TIPOVI (linija 249)` i `napraviMetak (linija 275)` u `brainSystem`.

Pažnja: `Weapon(5)` i `BRZINA_METKA = 14` obaraju „ulaz: pucanje stvara metak ka cilju” (očekuje `spremno` 10 i brzinu 9); `BRZINA_METKA = 14` obara i oba testa nišanjenja ispred mete („nisani ispred pokretne mete”, „nisani ispred mete i po y”), jer računaju vreme leta sa 9; `steta: 2` obara „sudar: metak igraca skida zivot protivniku” (očekuje da protivnik sa 2 života ostane sa 1). Promena trajanja metka ne obara nijedan test.

### 2.3 Paket života (health pickup)

Ovo je najveća izmena; dira četiri mesta, ali svako je mali dodatak.

Mesta:
- nova komponenta uz ostale (iznad `createEntity (linija 75)`),
- stvaranje paketa u `waveSystem (linija 287)` (poslednja linija sistema),
- novi red u listi `pogoci` u `collisionSystem (linija 181)`, plus zaštita od preteranog života u `azurirani (linija 192)`,
- crtanje u `renderSystem (linija 377)`, inače je paket nevidljiv.

Kako radi bez novog mehanizma: paket je entitet sa `Position`, `Collider` i `Lifetime`. Pogodak sa negativnom štetom igraču uvećava život, a `metak: k.id` troši paket jer `collisionSystem` svakom potrošenom entitetu postavlja `Lifetime(0)`, pa ga `cleanupSystem` obriše. Paket nema `Velocity`, pa se ne pomera. Stvara se van centra (200, 150), jer igrač počinje u centru i pokupio bi ga istog trena.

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
  Position: Position(200, 150), Collider: Collider(10), Lifetime: Lifetime(600), Pickup: Pickup(),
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

Pažnja: igrač pri skupljanju paketa dobija i rafal čestica, jer čestice nastaju za svaki entitet u `steta`. To je prihvatljivo (izgleda kao efekat skupljanja). Test „talas: prvi talas ima 3 protivnika na ivici” proverava `sledeciId` (očekuje 5, posle izmene je 6) i pada; to je očekivano.

### 2.4 Poeni po tipu protivnika

Mesto: `POENI (linija 207)` (tabela) i `zarada (linija 214)` u `cleanupSystem` (računanje).

Koraci:
1. Promeni brojeve u `POENI`.
2. Za poene koji rastu sa talasom, pomnoži u `zarada`.

```js
// samo brojevi
const POENI = {juri: 10, kruzi: 50, plasljiv: 15};
// poeni rastu sa talasom (svet je parametar cleanupSystem)
const zarada = uklonjeni.filter((e) => e.Enemy).reduce((zbir, e) => zbir + POENI[e.Enemy.tip] * svet.talas, 0);
```

Pažnja: obe varijante obaraju „ciscenje: mrtav protivnik donosi poene”: prva jer test očekuje 20 za `kruzi`, druga jer je u tom testu `svet.talas` 0, pa poeni ispadnu 0.

### 2.5 Duže premotavanje

Mesto: `ISTORIJA (linija 335)`, jedan broj. Koristi ga `okvir (linija 345)` u `.slice(-ISTORIJA)`.

Koraci:
1. Promeni broj frejmova (60 frejmova je jedna sekunda).

```js
const ISTORIJA = 1800;   // 30 sekundi
```

Memorija nije problem: istorija čuva reference na stare svetove, a nepromenjene komponente i netaknuti entiteti se dele između svetova (vidi deo 3). Premotavanje ide jedan frejm po koraku, pa 30 sekundi unazad traje 30 sekundi (pri brzini 1×).

Pažnja: pada „okvir: istorija ima gornju granicu” (posle 650 frejmova očekuje 600, a dobija 650); u testu treba povećati i broj frejmova i očekivanu vrednost.

### 2.6 Treća tema ili druga boja

Mesta: `TEME (linija 370)` (nova tema ili boja), `sledecaTema (linija 350)` (prelazak na treću temu) i CSS klasa za traku iznad platna (za treću temu obavezna).

Koraci za drugu boju: promeni heksadecimalnu vrednost u `TEME.neon` ili `TEME.retro`, npr. `igrac`.

Koraci za treću temu:
1. Dodaj objekat u `TEME` ispod `retro` (retro već ima zarez na kraju) sa svim ključevima (`pozadina`, `mreza`, `igrac`, `juri`, `kruzi`, `plasljiv`, `metak`, `cestice`, `sjaj`, `trag`, `oblik`); `oblik` je `krug` ili `kvadrat`.
2. Promeni `sledecaTema` da kruži kroz sva imena iz `TEME`.
3. Dodaj CSS klasu istog imena kao tema. Obavezna je: `renderSystem` postavlja `className` na ime teme, pa bez nje traka iznad platna nema ni pozadinu ni boju teksta (tekst bi bio crn na tamnoj stranici), a traka života bi bila nevidljiva.

```js
// 1. u TEME, ispod retro
ledeno: {pozadina: "#0a1a24", mreza: "#12303f", igrac: "#e8faff", juri: "#4fb7ff", kruzi: "#9be7ff", plasljiv: "#ffffff",
  metak: "#e8faff", cestice: ["#4fb7ff", "#ffffff"], sjaj: 10, trag: true, oblik: krug},

// 2. sledecaTema
const sledecaTema = (stanje) => {
  const imena = Object.keys(TEME);
  return {...stanje, tema: imena[(imena.indexOf(stanje.tema) + 1) % imena.length]};
};
```

```css
/* 3. u <style>: okvir, traka (boja teksta!), traka života, oznaka autopilota */
#igra.ledeno{background:#0a1a24;border:1px solid #12303f}
.ledeno #hud,.ledeno .tasteri,.ledeno #poruka{background:#0c2230;color:#9be7ff}
.ledeno #hud b{color:#ffffff}
.ledeno .traka{background:#12303f} .ledeno #zivot{background:#4fb7ff}
.ledeno #oznaka{border:1px solid #4fb7ff;color:#4fb7ff}
```

Pažnja: test „prekidaci” očekuje da se posle dva pritiska na T vrati `neon`; sa tri teme to više ne važi (dobija se `ledeno`), pa taj test treba prilagoditi (ne na odbrani, samo ako ponovo pokrećem testove).

### 2.7 Novi sistem (npr. trenje)

Mesta: nova funkcija iznad `korak (linija 308)` i jedno ime u `pipe` u `korak (linija 308)`.

Koraci:
1. Napiši sistem preko `naEntitetima`.
2. Dodaj ga u `pipe`, posle `movementSystem`.

```js
// trenje: čestice usporavaju
const frictionSystem = naEntitetima((e) => e.Particle ? {...e, Velocity: Velocity(e.Velocity.dx * 0.95, e.Velocity.dy * 0.95)} : e);

const korak = pipe(inputSystem, brainSystem, movementSystem, frictionSystem, collisionSystem, cleanupSystem, waveSystem, (svet) => ({...svet, frejm: svet.frejm + 1}));
```

Pažnja: trenje na igraču ili protivnicima ne bi imalo efekta, jer `inputSystem (linija 139)` i `brainSystem (linija 279)` svaki frejm iznova postavljaju njihovu brzinu. Trenje se vidi na entitetima kojima brzina traje: čestice i metci. Ako me traže trenje na igraču, moram da promenim `inputSystem` tako da komande dodaju ubrzanje umesto da postavljaju brzinu. Ako uslov bude `e.Bullet` umesto `e.Particle`, usporavaju metci.

Pažnja: proverio sam, nijedan postojeći test ne pada (čestice ne učestvuju u sudarima ni u odlukama autopilota). Sa `e.Bullet` bi se menjalo kad metak stiže do cilja, pa mogu da se pomere autopilot testovi u `okvir`.

### 2.8 Treći jezik (npr. nemački)

Mesta (tri): novi objekat u `JEZICI (linija 357)`, `sledeciJezik (linija 351)` (da kruži kroz sva imena) i, ako treba da se bira iz pregledača, uslov u `pokreni (linija 475)`. HTML se ne dira: svaki element već nosi `data-tekst`.

Koraci:
1. Dodaj objekat u `JEZICI` ispod `en` (`en` već ima zarez na kraju) sa svim ključevima: `poeni`, `talas`, `zivot`, `seme`, `brzina`, `autopilot`, `tasteri`, `kraj`, `telefon`, `nazad`, `oznaka`.
2. Promeni `sledeciJezik` da kruži kroz sva imena iz `JEZICI`.

```js
// 1. u JEZICI, ispod en
de: {poeni: "Punkte", talas: "Welle", zivot: "Leben", seme: "Seed", brzina: "Tempo", autopilot: "AUTOPILOT",
  tasteri: "WASD bewegen · Maus zielen und schießen · R zurückspulen · P Autopilot · T Thema · + − Tempo · N neues Spiel · L Sprache",
  kraj: "Spiel vorbei — Enter für ein neues Spiel", telefon: "Mit Tastatur und Maus gespielt — auf dem Handy siehst du dem Autopiloten zu",
  nazad: "← Projekte", oznaka: "DE"},

// 2. sledeciJezik
const sledeciJezik = (stanje) => {
  const imena = Object.keys(JEZICI);
  return {...stanje, jezik: imena[(imena.indexOf(stanje.jezik) + 1) % imena.length]};
};
```

Pažnja: test „jezik: prekidac i nova igra” pada (dva pritiska na L više ne vraćaju `sr` nego daju `de`; `novaIgra` posle jednog pritiska i dalje daje `en`). Test „jezici imaju ista polja” poredi svaki jezik sa srpskim, pa pada samo ako `de` nema neki ključ (ili ima višak); sa potpunim `de` prolazi. To mu je svrha: jezik bez ključa bi ostavio prazno mesto na stranici. Test „jezik nije deo sveta” prolazi.

---

## 3. Teorijska pitanja

**Zašto seme umesto `Math.random`?**
`Math.random` je nečista funkcija: svaki poziv vraća drugi broj, pa isti ulaz ne daje isti izlaz. Zato sistem koji je koristi ne može da se testira niti da se premota. Umesto toga svet nosi `seme`, a `sledeci (linija 81)` vraća par `[broj, novoSeme]`. `stanje.seme` je mali ceo broj (početno seme sa sata ili iz adrese, pa +1, +2 …), pa ga `promesaj` pre pravljenja sveta razbacuje po celom opsegu; bez toga susedna semena (taster N) daju skoro isti prvi slučajan broj, pa i skoro iste talase. Novo seme se vraća u svet, pa je „slučajnost” samo još jedan podatak i `waveSystem` ostaje čist. Isto seme daje isti talas, što testovi koriste, a premotavanje vraća i seme, pa posle premotavanja dolazi isti tok događaja. Sa uključenim autopilotom je to potpuno tačno: premotam, pustim R i isti svet daje iste komande, pa se igra ponavlja potez po potez; sa tastaturom igrač može da odigra drugačije i promeni ishod.

**Zašto `pokreni` čita sat ako je logika čista?**
`pokreni` poziva `Date.now` tačno jednom, da izabere početno seme (osim ako adresa nosi seme, npr. `Arena.html#4821`); zato svako učitavanje stranice daje drugu igru. To ne kvari čistoću jer je seme samo podatak koji se prosleđuje čistoj logici: ljuska je dozvoljeno nečisto mesto, a `okvir` i svi sistemi i dalje dobijaju seme kao argument. Isto seme daje istu igru, a traka iznad platna prikazuje seme, pa svaka partija može da se ponovi otvaranjem `Arena.html#<seme>`; premotavanje nije dirnuto jer vraća stari svet zajedno sa njegovim semenom.

**Zašto imutabilnost nije skupa?**
Spread `{...e, Position: ...}` kopira samo plitak omotač entiteta; sve komponente koje se ne menjaju (`Collider`, `Health`, `Enemy`, `Brain`) ostaju isti objekti na koje pokazuju i stari i novi entitet. Isto važi za niz `entiteti`: `map` pravi novi niz, ali entiteti koje funkcija vrati nepromenjene (`return e`) su isti objekti. Zajedničko je dakle ono što nijedan sistem nije taknuo (netaknute komponente i čitavi entiteti); entitet koji se kreće dobija novu `Position` svaki frejm, pa se on ne deli celim. Zato 600 svetova u istoriji nisu 600 punih kopija nego mnogo referenci na delimično zajedničke objekte. Zauzvrat dobijam premotavanje (stari svet je netaknut), lako testiranje i sigurnost da sistem ne može greškom da pokvari tuđe podatke.

**Šta je ovde nečisto i zašto baš to?**
Nečisto je samo ono što mora da dodirne spoljni svet: objekat `sirovo` koji pune osluškivači (browser šalje događaje), `let stanje` i `let proslo` u `pokreni` (nešto mora da pamti trenutno stanje između frejmova), `requestAnimationFrame` (satni signal browsera), `renderSystem` (crtanje je sporedni efekat po definiciji) i početni izbor jezika iz `navigator.language` (pregledač je spoljni svet; čita se jednom u `pokreni`, a dalje je jezik samo podatak u stanju). Sva logika igre, od `okvir` do poslednjeg sistema, je čista i vraća nove vrednosti; nečista mesta su svedena na ivicu koja povezuje čistu logiku sa browserom.

**Zašto je strategija funkcija u komponenti?**
Komponenta `Brain (linija 68)` čuva funkciju `(protivnik, svet) => {dx, dy, puca}`, pa `brainSystem` samo poziva `e.Brain.strategija(e, svet)` i ne zna koji je tip protivnika. Novo ponašanje je nova funkcija, bez novog `if` u sistemu. Ponašanja se mogu i slagati: `beziKadJeRanjen(juri)` je funkcija višeg reda koja prima strategiju i vraća novu koja beži kad je protivnik ranjen, a inače radi isto što i `juri`. Funkcija kao podatak zamenjuje `switch` po tipu i nasleđivanje, kojih u funkcionalnom stilu nema.

**Šta je ECS i kako se slika na ovaj fajl?**
ECS (entity-component-system) deli igru na tri vrste stvari. Entitet je samo identifikator sa skupom komponenti: ovde običan objekat koji pravi `createEntity (linija 75)`, npr. `{id, Position, Velocity, Health, Player}`. Komponenta je čist podatak bez ponašanja, ovde fabrika kao `Position (linija 62)`; jedini namerni izuzetak je `Brain`, koja drži funkciju (strategiju); oznake poput `Player` i `Enemy` su prazni ili skoro prazni objekti koji služe samo za filtriranje. Sistem je funkcija koja obrađuje entitete koji imaju komponente koje su joj potrebne, ovde `svet => svet`, npr. `movementSystem (linija 153)` dira samo entitete sa `Position` i `Velocity`. Ponašanje nastaje kombinovanjem komponenti, ne nasleđivanjem: igrač i protivnik dele `Health` i `Collider`, pa ih `collisionSystem` obrađuje isto.

**Šta radi `pipe` i zašto `reduce`?**
`pipe (linija 77)` prima listu funkcija i vraća funkciju koja ih primenjuje redom sleva nadesno: izlaz jedne je ulaz sledeće. `reduce` je tu prirodan jer prolazi kroz listu i nosi akumuliranu vrednost: početna vrednost je ulaz `x`, a svaki korak primenjuje sledeću funkciju na ono što je do sada dobijeno. `korak (linija 308)` je zato isto što i `inputSystem` pa `brainSystem` pa dalje, napisano kao jedna kompozicija. Novi sistem se dodaje tako što se doda jedno ime u `pipe`.

**Zašto je `okvir` čist i šta se time dobija?**
`okvir (linija 339)` prima staro stanje i sirovi ulaz i vraća novo stanje; ne menja ništa i ne dodiruje browser (ulaz mu stiže kao argument). Zato se testira običnim pozivom i poređenjem rezultata, bez prozora i bez tastature: test sam sastavi `sirovo` i stanje. Zato je moguće i premotavanje: stari svet je i dalje čitav i netaknut, pa `okvir` samo uzme poslednji iz istorije kad je pritisnut R (ako je istorija prazna, samo postavi `premotava: true` i svet miruje). Autopilot se uklapa na isti način: samo bira odakle dolaze komande, a `komandeAutopilota (linija 312)` je takođe čista (nišani ispred pokretne mete, pa test može da proveri tačku nišanjenja običnim pozivom).

**Zašto petlja radi tačno 60 koraka u sekundi, a ne jedan korak po frejmu?**
`requestAnimationFrame` zove petlju onoliko puta koliko monitor osvežava sliku: 60, 120 ili 144 puta u sekundi. Kad bi se po pozivu radio jedan korak, igra bi na brzom monitoru bila dvostruko brža. Zato `petlja (linija 506)` iz vremena `sada` računa koliko je koraka dospelo (`TRAJANJE_KORAKA (linija 336)` = 1000/60 ms, podeljeno sa `stanje.brzina`) i pravi ih `while` petljom, pa tek onda crta. Posle duže pauze (drugi tab, više od 250 ms) vreme se resetuje da igra ne bi nadoknađivala stotine koraka. Posledica je da se brojevi u igri (pauza oružja, trajanje metka, 600 frejmova istorije) uvek mere u koracima pri 60 u sekundi pri brzini 1×, na svakom računaru isto.

**Zašto testovi traže http i kako se pokreću?**
`test.html` učitava `Arena.html` preko `fetch`, a browser ne dozvoljava `fetch` za fajlove sa `file://` adrese (bezbednosno ograničenje), pa stranica mora da se otvori preko lokalnog servera. Iz korena arhive (`Sve`) pokrenem `python -m http.server 8765`, pa u browseru otvorim `http://localhost:8765/funkcionalno%20programiranjee/FP/Projekat/test.html`. Stranica ispisuje `SVE PROLAZI (73)` ili spisak testova koji padaju. Testovi postavljaju `window.TESTIRANJE = true`, zato `Arena.html` ne pokreće igru (`if (!window.TESTIRANJE) pokreni();`, poslednja linija skripte), nego samo definiše funkcije.

---

## Kontrole i kako pokazati autopilota

| Taster | Šta radi | Šta time pokazujem |
|---|---|---|
| WASD, miš | kretanje, nišan i pucanje | ulaz: `komandeSaTastature (linija 114)` |
| R | premotavanje | stari svetovi u istoriji su netaknuti (`okvir (linija 339)`); sa praznom istorijom R ne radi ništa, svet miruje (nema treperenja između dva frejma) |
| P | autopilot | komande dolaze iz `komandeAutopilota (linija 312)` umesto sa tastature |
| T | tema | sve boje i oblici su podaci u `TEME (linija 370)` |
| + / − | brzina igre 0.5×–8× | `promeniBrzinu (linija 355)`: pomnoži sa 2 ili 0.5, ograniči na [0.5, 8]; petlja deli vreme koraka sa `stanje.brzina` (`petlja (linija 506)`). Logika igre ne zna za brzinu: isti čist `okvir`, samo se zove češće. |
| N | nova igra sa sledećim semenom | `novaIgra (linija 353)`: `stanje.seme` je početno seme (sa sata ili iz adrese), a N daje to seme + 1, + 2 …; `promesaj` ga razbacuje, pa susedna semena daju vidno različite talase. Isto seme uvek daje istu igru, drugo seme daje druge talase. Tema, jezik, autopilot i brzina ostaju. |
| L ili klik na oznaku `SR` / `EN` u traci | jezik (srpski / engleski) | `sledeciJezik (linija 351)` menja samo `stanje.jezik`; `renderSystem` iz `JEZICI (linija 357)` upiše sve tekstove. Početni jezik je iz pregledača, a čita se jednom u `pokreni` (linija 475). Jezik ostaje posle N i posle premotavanja (nije deo sveta). |
| Enter | nova igra posle kraja | isto kao N, samo kad je igra završena |

Svako učitavanje stranice je druga igra (nasumično seme sa sata, prikazano u traci iznad platna). Da ponovim tačno istu igru, otvorim `Arena.html#<seme>`, npr. `Arena.html#4821`; taster N daje sledeće seme (+1). Tasteri + i − rade i na srpskom rasporedu (ukucani znak ili fizički taster), a puca samo levo dugme miša.

Kako pokazati autopilota: uključim P, pa nekoliko puta + da se vidi kako igra sama i brzo; pritisnem N da vidim drugo seme (drugačiji talasi, isti autopilot); pa R da premotam i pokažem da je prošlost samo niz sačuvanih svetova. Pošto autopilot nema slučajnosti (isti svet daje iste komande), posle premotavanja i puštanja R igra ponovo ide istim potezima. Privlačenje ka centru u `kaCentru` je 0.0001 (ranije 0.00002): izmereno je da autopilot sa slabijim privlačenjem na većini semena završi zaglavljen u uglu, a jače ga drži podalje od uglova.

---

## Najteža mesta, red po red

**`brainSystem (linija 263)`**: tri koraka, filter, map, map.
1. Linija 264 i 265: nađem igrača; ako ga nema, svet ostaje isti.
2. `kaIgracu (linija 266)`: jedinični vektor od protivnika ka igraču (nula-vektor ako su na istom mestu).
3. `mozeDaPuca (linija 268)`: pet uslova spojenih sa `&&`, svaki u svojoj liniji (269 do 273), redom: ima `Brain`, ima `Weapon`, pauza je prošla (`svet.frejm >= spremno`), strategija kaže `puca`, i smer nije nula-vektor. `&&` staje na prvom uslovu koji ne važi, pa se strategija pita tek kad entitet ima spremno oružje.
4. `strelci (linija 274)`: `filter` ostavi samo one koji u ovom frejmu pucaju.
5. `metci (linija 275)`: `map` od svakog strelca pravi metak; `id` je `sledeciId + i`, pa su svi različiti.
6. `entiteti (linija 276)`: `map` svakom protivniku postavi novu brzinu iz strategije; ako je u `strelci`, dobije i novo `Weapon` sa `spremno = frejm + pauza`. Strategija se zove najviše dvaput (u `mozeDaPuca` i ovde): `mozeDaPuca` staje na prvom uslovu koji ne važi, pa je pita samo za entitet sa spremnim oružjem; dvaput je bezbedno jer je čista.
7. Poslednja linija: stari entiteti sa novim brzinama plus metci, a `sledeciId` poraste za broj metaka.

**Rafal čestica u `collisionSystem (linija 175)`**: `rafal (linija 199)` je `reduce`, a ne `map`, jer svaki slučajan broj traži seme iz prethodnog poziva. `sledeci(s.seme)` vraća `[broj, novoSeme]`; akumulator `{seme, cestice}` nosi trenutno seme kroz korake, a `map` bi svakom koraku dao isto početno seme (sve čestice iste brzine). Početna vrednost je `svet.seme`, a na kraju se `rafal.seme` vraća u svet. Isto tako `id` čestice je `sledeciId + s.cestice.length`, što zavisi od toga koliko ih je već napravljeno.

**`kruzi (linija 229)`**: `u` je smer ka igraču (linija 231), `d` rastojanje (232), `k = (d - 220) / 100` je odstupanje od željenih 220 px (233). Tangenta na krug oko igrača je `(-u.y, u.x)`, a `u * k` je radijalna ispravka: predaleko (k > 0) vuče ka igraču, preblizu (k < 0) odgurne. Zbir se normalizuje sa `smer` (235) i množi sa 2 (236). Na tačno 220 px je `k = 0`, pa ide čista tangenta; zato ga test „kruzi na zeljenom rastojanju ide po tangenti” proverava.

**`sledeci (linija 81)`**: linearni kongruentni generator, `novoSeme = (seme * 1664525 + 1013904223) % 2^32`. Seme je uvek manje od 2^32, a 1664525 je manje od 2^21, pa je proizvod manji od 2^53, najvećeg celog broja koji se u `double` čuva tačno; zato je množenje tačno i isti ulaz daje isti izlaz na svakom računaru. Broj u [0, 1) je `novoSeme / 2^32`.

**Autopilot, `komandeAutopilota (linija 312)`**:
- `meta (linija 318)`: `reduce` bira najbližeg protivnika (rastojanje bez korena).
- `bliske (linija 320)`: pretnje bliže od 180 px (protivnici i njihovi metci).
- `odbijanje (linija 323)`: vektor od pretnje ka igraču, podeljen rastojanjem na kvadrat (jače što je bliže); `kaCentru (linija 322)` je slabo privlačenje ka centru; `zbir (linija 324)` ih sabira.
- `znak (linija 325)`: mrtva zona; ispod 0.0005 je nula, inače `Math.sign`, pa je kretanje 1, -1 ili 0, kao na tastaturi.
- Nišan (linije 327 do 330): nišani se tamo gde će meta biti: `pozicija + brzina mete * vreme leta`, a vreme leta je rastojanje podeljeno brzinom metka (`BRZINA_METKA`); tačka se ograničava funkcijom `ogranici`, kao kretanje protivnika.

---

## Poznata ograničenja

- Ovo je moj projekat i nijedan odgovor u ovom dokumentu nije zvaničan ključ; proveri ga sa profesorovim primerom (`Vezbe9(FlappyBird).html`) ako se nešto ne slaže.
- Svako učitavanje stranice počinje od drugog semena: sa sata ili iz adrese (`pokreni (linija 473)`, linija 474). Tvrdnja „isto seme, ista igra” proverena je samo u Chrome-u; drugi browseri mogu da daju drugačiji poslednji bit za `Math.hypot`, `cos` i `sin`. Taster N ili Enter posle kraja daje početno seme + 1, + 2, … (`novaIgra (linija 353)`: `stanje.seme + 1`); to je seme igre, a ne seme sveta koje troše talasi i čestice (seme sveta je `promesaj(seme)`, da susedna semena ne daju skoro iste talase). Isto seme uvek daje istu igru, a prikazano je u traci iznad platna.
- Ograničenje veličine fajla `Arena.html` je 520 linija, po odluci korisnika (prvobitno 480, pa 500).
- Izabrani jezik se ne pamti između učitavanja: svako učitavanje počinje od jezika pregledača (`pokreni (linija 475)`), a taster L ili klik na oznaku ga menja samo do zatvaranja stranice.
- Jedan metak koji istovremeno preklapa dva protivnika šteti obojici: `collisionSystem (linija 182)` pravi po jedan pogodak za svakog preklopljenog protivnika, a metak se troši jednom.
- Protivnici nastaju na ivici arene (`waveSystem (linija 296)`: izbor ivice), ali nikad bliže od 150 px igraču: ako bi tačka bila bliže, uzima se simetrična tačka kroz centar arene (`RAZMAK_TALASA`); `movementSystem` ih odmah drži unutar arene.

---

## Objava (tek posle odbrane, uz izričito odobrenje)

Ništa od ovoga se ne radi pre odbrane i bez mog izričitog odobrenja. Ovde je samo uputstvo. Odnosi se na sajt portfolija, ne na privatni GitHub repo ovog projekta.

1. Otvori repo portfolija (lokalnu kopiju).
2. Kopiraj `Arena.html` iz ovog foldera u repo portfolija kao `public/arena/index.html`.
3. Ne objavljuju se: `test.html`, `mockup-izgled.html`, snimci ekrana (`snimci/neon.jpg`, `snimci/retro.jpg`) i svi `.md` fajlovi (`ODBRANA.md`, `DIZAJN.md`, `PLAN.md`) ne idu na sajt portfolija; u privatnom GitHub repou projekta ostaju kao i svi ostali fajlovi.
4. Proveri da link `← Projekti` u dnu stranice (`href="/"`) vodi na početnu stranu portfolija.
5. Tek tada, na izričit zahtev, commit i objava u repou portfolija.
