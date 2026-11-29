# Návrh obrazoviek – Malý astronóm

Návrh obrazoviek, ich prvkov a navigácie medzi nimi. 
Súvisiaca úloha: #53 Navrhnúť obrazovky, ikony a navigáciu hry.

## Navigácia medzi obrazovkami

Pravidlá navigácie:

- Z každej obrazovky sa dá jedným kliknutím vrátiť o krok späť (tlačidlo vľavo hore).
- Okná (karta objavu, kvíz, pokus, denník) sa otvárajú nad hrou a zatvárajú tlačidlom vpravo dole alebo hore.
- Robot Astrom je vľavo dole na mape, pri planéte aj na povrchu a vždy radí, čo robiť ďalej.

## 1. Úvodná obrazovka

![Úvodná obrazovka](wireframes/01-uvodna-obrazovka.png)

1. **Názov hry a robot Astrom** – prvé, čo hráč uvidí. Nad názvom krátky podtitul, pod ním jedna veta o tom, o čom hra je.
2. **Hrať** – najväčšie tlačidlo, žlté.
3. **Koniec** – zatvorí hru.

Pozadie: 3D pohľad na Slnečnú sústavu, ktorý sa pomaly otáča.

## 2. Mapa Slnečnej sústavy

![Mapa](wireframes/02-mapa.png)

1. **Slnko a planéty** – planéty obiehajú po dráhach, pri každej je štítok s menom.
2. **Raketa a tlačidlo Preskúmať** – keď raketa priletí k planéte, objaví sa pod ňou tlačidlo s jej menom.
3. **Astrom s bublinou** – rada, kam letieť ďalej.
4. **Priblíženie mapy** – tlačidlá + a − pre tých, ktorí nemajú koliesko myši.

Ovládanie: hráč klikne do vesmíru a drží tlačidlo myši, raketa letí za kurzorom. Klik na meno planéty pošle raketu k nej.

## 3. Pri planéte (obežná dráha)

![Pri planéte](wireframes/03-pri-planete.png)

1. **Odletieť na mapu** – dá sa kedykoľvek, rozrobený postup sa uloží.
2. **Planéta** – veľká, vľavo. Otázniky na nej sú objavy zelená fajka znamená nájdený objav.
3. **Panel planéty** – typ, názov a krátky popis planéty.
4. **Pristáť** – hlavná akcia na tejto obrazovke.
5. **Zoznam úloh** – tri objavy a kvíz. Splnené úlohy sú zelené, kvíz je sivý, kým nie sú nájdené všetky objavy.
6. **Denník** – otvorí vesmírny denník.
7. **Astrom** – krátka zaujímavosť o planéte.

## 4. Karta objavu

![Karta objavu](wireframes/04-karta-objavu.png)

1. **Ilustrácia** – obrázok k objavu.
2. **Nadpis a text** – krátky, najviac 3 až 4 vety primerané veku.
3. **Zapísať do denníka** – objav sa uloží do denníka.

## 5. Kvíz

![Kvíz](wireframes/05-kviz.png)

1. **Kde sme a otázka** – teleso, poradie otázky a otázka veľkým písmom.
2. **Tri odpovede** – veľké tlačidlá, poradie sa zamieša.
3. **Spätná väzba** – po správnej odpovedi zelené vysvetlenie, po nesprávnej nápoveda a nový pokus. Kvíz sa neznámkuje.
4. **Neskôr a Ďalšia otázka** – kvíz sa dá prerušiť a neskôr dokončiť.

## 6. Pokus

![Pokus](wireframes/06-pokus.png)

1. **Úloha** – čo má hráč nájsť alebo nastaviť.
2. **Model** – vľavo pohľad zhora, vpravo to, ako jav vidíme zo Zeme.
3. **Posúvač** – hráč ním mení polohu (Mesiaca, planéty, času).
4. **Stav** – čo práve vidíme, napríklad fáza Mesiaca.
5. **Ďalej** – odomkne sa, až keď je úloha splnená; na konci pokusu sa zobrazí krátke zhrnutie.

## 7. Povrch planéty

![Povrch planéty](wireframes/07-povrch-planety.png)

1. **Späť na obežnú dráhu.**
2. **Raketa, astronaut a robot** – astronaut chodí po povrchu šípkami alebo klávesmi W A S D, Astrom letí vedľa neho.
3. **Maják s objavom** – žiariaci stĺp s otáznikom; keď k nemu astronaut dôjde, otvorí sa karta objavu.
4. **Panel povrchu** – názov, gravitácia v porovnaní so Zemou a tlačidlá „choď tam“, ktoré astronauta pošlú k objavu.

## 8. Vesmírny denník

![Vesmírny denník](wireframes/08-dennik.png)

1. **Názov a Zavrieť.**
2. **Zoznam telies** – vybrané teleso je zvýraznené.
3. **Karty** – nájdené objavy s obrázkom a textom, nenájdené sú prázdne s textom „zatiaľ neobjavené“.

## Plánované neskôr

Tieto časti návrh zatiaľ nezahŕňa, pribudnú v ďalších verziách:

| Horná lišta na mape | rýchly prístup k denníku a ďalším obrazovkám |
| Body a hodnosti | ukazovateľ bodov a hodností za splnené úlohy |
| Výber rakety | výber rakety a jej farby na úvodnej obrazovke |
| Porovnanie planét | veľkosti a vzdialenosti planét v skutočnom pomere |
| Hviezdna obloha | spájanie hviezd do súhvezdí |
| Záverečná misia | zoradenie planét od Slnka a diplom |
| Nastavenia a Autori | zvuk, celá obrazovka, mená členov tímu |
| Sondy a záložky v denníku | sondy, slovenské osobnosti a odznaky |
| Radar a vzorky hornín | malá mapa okolia a zbieranie vzoriek na povrchu |
