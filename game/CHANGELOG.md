# Záznam zmien

## 0.3 – rozpracované
- Venuša: panel planéty má záložky Fakty, Predstavy (kedysi × dnes), Sondy a Kvíz (P02)
- Kvíz bez známok – po odpovedi sa ukáže správna možnosť a vysvetlenie
- Obsah planét sa číta z `data/planets/<id>.json`; planéty bez súboru ukazujú „Čoskoro“
- Pristátie na Venuši (P02): tlačidlo „Pristáť na povrchu“ v paneli planéty (ak má JSON kľúč `landing`),
  nová scéna `scripts/surface.gd` – oranžové šero a hmla, ploché kamene, sopka v diaľke, raketa zosadne zhora
- Na povrchu 5 otáznikov (kamene, sopka, obloha, teplomer, tlakomer), Astrom ich vysvetlí
- Ukazovateľ „Štít lode“ pomaly klesá (150 s); pri 20 % Astrom upozorní, pri 0 % loď sama odštartuje – bez trestu
- Tlačidlo „← Odštartovať“ vráti hráča do panela planéty

## 0.2 – planéty a prvé preskúmanie
- Osem planét na dráhach so štítkami, Saturn s prstencom (#79)
- Úvodný rozhovor s robotom Astromom a rady na mape (#48)
- Tlačidlo Preskúmať a panel planéty s popisom (#49)
- Raketa sa pri planéte drží s ňou na dráhe

## 0.1 – základ mapy
- 3D mapa so Slnkom a hviezdnym pozadím (#79)
- Raketa riadená myšou, robot Astrom na úvodnej obrazovke (#52)
- Úvodná obrazovka (#53)
