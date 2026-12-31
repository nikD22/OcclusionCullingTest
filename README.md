# Godot – Kamera in izris: Occlusion culling

**Ali zakriti objekti zmanjšajo delo izrisa?**

Occlusion culling preskoči izrisovanje 3D-predmetov, ki so iz zornega kota kamere v celoti zakriti z bližnjo geometrijo, s čimer se zmanjša nepotrebna obremenitev grafičnega procesorja (GPU). 

Demonstracija: Occlusion culling se lahko med delovanjem vklopi in izklopi, v simulacijo se lahko podajo/odvzamejo objekti ki obremenijo izris, stena naredi prozorna in tako prikaže ali se za njo res nič ne izriše.

![Zaslonski posnetek](docs/occlusionCulling.gif)

[Video](docs/occlusionCulling.mp4) 

---

## Utemeljitev izbire

Temo sem izbral saj se mi optimizacije igre zdijo zanimive.

Occlusion culling je primer optimiacije, ki ni primerna za vsako igro, saj povzroča dodatno delo za CPU ki mora preverjati kateri objekti so popolnoma zakriti. Zaradi tega je koristno imeti nekakšno merilo, s katerim lahko ugotovimo, če nam Occlusion culling sploh pomaga.

---

## Demonstracija

- **Occlusion culling:** Godot na CPU preveri, kateri objekti so v celoti skriti za okluderjem, in jih ne pošlje v izris.
- **Okluder:** `OccluderInstance3D` z obliko `BoxOccluder3D`, ločen od vidne stene. Zato culling deluje tudi, ko je stena prozorna.
- **Izpis:** stanje cullinga, izrisani objekti, draw calls, primitivi, CPU in GPU čas ter FPS.

## Navodila za uporabo

1. V Godot 4 izberi **Import** in odpri `project.godot`.
2. Pritisni **F5**.

| Tipka | Dejanje |
|---|---|
| **O** | occlusion culling vklop/izklop |
| **T** | prozorna stena vklop/izklop |
| **← / →** | premik kamere |
| **↑ / ↓** | ±500 objektov |
| **S** | shranitev trenutne meritve → `rezultati.csv` |

## Rezultati meritev
 
Vsaka vrednost je povprečje 300 sličic/frames. 

| Objekti v sceni | Culling | Izrisani objekti | Draw calls | Trikotniki | CPU (ms) | GPU (ms) | Frame (ms) |
|---:|:---:|---:|---:|---:|---:|---:|---:|
| 500 | NE | 502 | 5 | 834 914 | 0,50 | 0,79 | 2,56 |
| 500 | DA | 2 | 2 | 14 | 1,46 | 0,22 | 4,17 |
| 2000 | NE | 2002 | 5 | 3 336 914 | 1,01 | 2,44 | 4,19 |
| 2000 | DA | 2 | 2 | 14 | 2,19 | 0,24 | 6,00 |
| 4000 | NE | 4002 | 5 | 6 670 358 | 1,11 | 4,74 | 5,17 |
| 4000 | DA | 2 | 2 | 14 | 1,82 | 0,22 | 4,66 |
| 6000 | NE | 6002 | 5 | 10 008 014 | 1,31 | 7,05 | 7,57 |
| 6000 | DA | 2 | 2 | 14 | 1,88 | 0,22 | 4,66 |
| 8000 | NE | 8002 | 5 | 13 344 914 | 1,66 | 9,39 | 9,89 |
| 8000 | DA | 2 | 2 | 14 | 1,98 | 0,22 | 5,12 |
| 10000 | NE | 10002 | 5 | 16 678 358 | 2,45 | 11,65 | 12,14 |
| 10000 | DA | 2 | 2 | 14 | 1,82 | 0,23 | 4,31 |

*opomba: 2 objekta ki sta vedno izrisana sta stena in tla. Meritve so bile vzete ko je stena zakrivala vse objetke*

**Ugotovitve:**
 
-  Occulision culling v vseh meritvah zmanjša delo izrisa: ostaneta le stena in tla (14 trikotnikov), GPU čas pa pade na približno 0,22 ms.
- Pri 500 in 2000 objektih je čas sličice s cullingom daljši, ker dodatno delo CPU stane več, kot prihranimo.
- Pri 4000 objektih in več je čas sličice s cullingom krajši. Pri 10000 je 3x hitrejši.
 

## Scenariji uporabe

Occlusion culling je uporaben pri:

1. **Notranjih prostori:** stene skrijejo sosednje sobe, v sami sobi ni veliko objektov.
2. **Mestu:** stavbe zakrivajo ulice za njimi.
3. **Hribovitem terenu:** hrib skrije objekte za seboj.
4. **Labirintu:** tuneli so kratki, pred sabo ne vidiš več kot par zidov.

Ni pa primeren pri:
1. **Simularnju dinamičnih/uničljivih okoljih:** occlusion culling se za skrivanje objektov zanaša na statično, vnaprej izračunano geometrijo
2. **Preprosti geometriji / malo objektov:** takšne igre tipično nimajo dovolj objektov / objekti niso dovolj kompleksni da bi dodatna obremenitev bila potrebna
3. **Manj zmogljivih napravah:** dodatna obremenitev lahko povzroči več škode


## Kritična Ocena

- Culling ni zastonj, saj CPU porabi čas za preverjanje. Če je zakritih objektov malo, se lahko ne splača.
- Meritev velja le za to sceno in en računalnik.
