# Romania Turbo: plan de optimizare și validare

Acest document definește modul de lucru pentru ramura `romania-turbo`. Scopul este un Tesseract optimizat pentru OCR în limba română și procesarea documentelor PDF foarte mari pe Windows x64, fără regresii de acuratețe.

## Principii

1. **Acuratețea înaintea vitezei.** Nicio optimizare a motorului nu se acceptă doar pe baza timpului de execuție.
2. **Compatibilitate.** Păstrăm API-ul public Tesseract și comportamentul standard; modificările specifice proiectului trebuie să fie opționale.
3. **Memorie controlată.** Pentru PDF-uri lungi, procesarea trebuie făcută incremental, fără încărcarea tuturor paginilor/rasterelor simultan.
4. **Reproductibilitate.** Orice rezultat de performanță trebuie să includă versiunea, modelul lingvistic, DPI, OEM/PSM, numărul de fire și hardware-ul.
5. **Offline și Windows.** Livrarea finală trebuie să poată funcționa fără acces la internet după instalare și să includă dependențele/modelul necesare.

## Profilul-țintă

- Sistem: Windows 10/11 x64.
- Hardware de referință pentru testele locale: CPU Intel Core i5 generația a 8-a, 12 GB RAM; GPU NVIDIA GTX 1050 2 GB.
- Limbă principală: `ron` (română, inclusiv ă, â, î, ș, ț).
- Documente: PDF-uri scanate și PDF-uri mixte, inclusiv loturi de aproximativ 900–1000 de pagini.
- Motoare de comparație: Tesseract LSTM (`--oem 1`) și RapidOCR, măsurate separat.

GPU-ul nu este presupus a accelera Tesseract LSTM. Optimizarea inițială se concentrează pe CPU, I/O, rasterizare, reutilizarea instanțelor API și limitarea memoriei.

## Plan în etape

### Etapa 1 — măsurare de bază

- Construim Tesseract x64 în configurație Release, cu instrucțiunile CPU disponibile în mod sigur pentru sistemul țintă.
- Înregistrăm timpii pentru un set fix de imagini românești și un PDF reprezentativ.
- Măsurăm separat rasterizarea PDF, OCR-ul și exportul.
- Înregistrăm memoria maximă și numărul de pagini procesate cu succes.
- Comparăm ieșirea text cu o referință verificată, inclusiv diacriticele.

### Etapa 2 — optimizări cu risc redus

- Evaluăm setările de compilare Release și SIMD deja suportate de Tesseract/Leptonica.
- Evităm suprasubscrierea CPU: un singur nivel de paralelizare trebuie să controleze concurența.
- Procesăm paginile în loturi mici și eliberăm imediat imaginile intermediare.
- Reutilizăm o instanță `TessBaseAPI` în cadrul unui worker, cu inițializare și eliberare corecte.
- Măsurăm `OMP_THREAD_LIMIT` și setările OpenMP; nu presupunem că mai multe fire înseamnă automat mai rapid.

### Etapa 3 — integrare PDF

- Detectăm paginile cu text selectabil și extragem textul existent fără OCR, atunci când utilizatorul alege această opțiune.
- Rasterizăm și recunoaștem numai paginile scanate sau paginile fără text util.
- Păstrăm ordinea paginilor și raportăm separat paginile extrase direct, OCR-izate sau eșuate.
- Nu păstrăm toate bitmap-urile în RAM; folosim fișiere temporare și curățare garantată.
- Exportăm incremental sau pe loturi, apoi finalizăm documentul.

### Etapa 4 — acceptanță

O modificare este acceptată numai dacă:
- trec testele existente relevante;
- nu pierde pagini și nu produce pagini goale;
- diacriticele românești rămân corecte;
- diferențele de text sunt analizate, nu doar numărate;
- timpul și memoria sunt comparate pe același set de date;
- există fallback la comportamentul standard.

## Protocol de benchmark

Pentru fiecare rulare se notează:

| Câmp | Valoare |
| --- | --- |
| Commit | SHA Git |
| OS / CPU / RAM | configurația exactă |
| Tesseract / Leptonica | versiuni |
| Model | `ron` și sursa/modelul exact |
| OEM / PSM / DPI | valori exacte |
| Fire | setările OpenMP și worker-ele PDF |
| PDF | număr pagini și dimensiune |
| Rezultat | pagini reușite/eșuate |
| Performanță | secunde totale și pagini/minut |
| Memorie | RAM maximă observată |
| Calitate | comparație cu textul de referință |

Nu comparăm rezultate obținute cu DPI, modele sau setări diferite ca și cum ar fi echivalente.

## Limite explicite

- Nu modificăm implicit pragurile de recunoaștere sau decodarea LSTM pentru a câștiga viteză.
- Nu activăm paralelizare nelimitată.
- Nu eliminăm RapidOCR din aplicația OCR Romania Pro.
- Nu declarăm motorul „mai rapid” până când benchmark-urile repetate confirmă câștigul fără regresie de calitate.

## Următorii pași tehnici

1. Identificarea punctelor de intrare pentru recunoaștere și a opțiunilor SIMD/OpenMP existente.
2. Stabilirea unui set de teste românești cu text de referință.
3. Adăugarea unui benchmark reproductibil pentru procesarea în loturi.
4. Abia apoi, modificări mici și măsurabile în codul motorului.
