# Záznam zmien

## 0.3 – rozpracované
- Venuša: panel planéty má záložky Fakty, Predstavy (kedysi × dnes), Sondy a Kvíz (P02)
- Kvíz bez známok – pri nesprávnej odpovedi Astro poradí (pole `hint`) a hráč skúša znova; po správnej sa ukáže vysvetlenie
- Obsah planét sa číta z `data/planets/<id>.json`; planéty bez súboru ukazujú „Čoskoro“
- Pristátie na Venuši (P02): tlačidlo „Pristáť na povrchu“ v paneli planéty (ak má JSON kľúč `landing`),
  nová scéna `scripts/surface.gd` – oranžové šero a hmla, ploché kamene, sopka v diaľke, raketa zosadne zhora
- Na povrchu 5 otáznikov (kamene, sopka, obloha, teplomer, tlakomer), Astro ich vysvetlí
- Ukazovateľ „Štít lode“ pomaly klesá (150 s); pri 20 % Astro upozorní, pri 0 % loď sama odštartuje – bez trestu
- Tlačidlo „← Odštartovať“ vráti hráča do panela planéty
- Merkúr (P01): fakty, predstavy, sondy (Mariner 10, MESSENGER, BepiColombo), 6 otázok v kvíze a pristátie
- Vzhľad povrchu sa nastavuje v `landing.look` (farby, hmla, svetlo, tiene, kamene, krátery);
  nové predmety pod otáznikmi: kráter, Slnko na oblohe, ľad v tieni
- Mars (P04 – povrch, voda a sondy): fakty, 4 predstavy o vode a Marťanoch, 9 sond od Marinera 4
  po Rosalind Franklin, 6 otázok a pristátie so 6 otáznikmi (rover, oblé kamienky, ľad, sopka, Slnko, teplomer)
- Nové predmety na povrchu: rover a oblé kamienky

## 0.2 – planéty a prvé preskúmanie
- Osem planét na dráhach so štítkami, Saturn s prstencom (#79)
- Úvodný rozhovor s robotom Astrom a rady na mape (#48)
- Tlačidlo Preskúmať a panel planéty s popisom (#49)
- Raketa sa pri planéte drží s ňou na dráhe

## 0.1 – základ mapy
- 3D mapa so Slnkom a hviezdnym pozadím (#79)
- Raketa riadená myšou, robot Astro na úvodnej obrazovke (#52)
- Úvodná obrazovka (#53)
