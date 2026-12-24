# Data sources

| Content | Source | License | Notes |
|---|---|---|---|
| Quran text, page and juz starts | quran-text 0.1.0 `hafs.json` (KFGQPC Uthmanic Hafs v3.0) | Terms in `licenses/quran-text-and-KFGQPC-terms.txt` | Trimmed copy in `assets/quran/hafs.json`, sha256 `04198f05…3790e4`. Integrity (114/6236/604/30) is checked at load. **Confirm the KFGQPC terms permit your distribution before publishing.** |
| Hadith wording in adhkar | fawazahmed0/hadith-api (`ara-bukhari`, `ara-muslim`) | Unlicense | Text sliced exactly from the source by `tools/hadith_slice.py`; references are the source's numbering. |
| Quranic supplications | Whole ayahs from the Quran data above | as above | |
| Prayer algorithm | Dart port of Adhan JS 4.4.6 | MIT (`licenses/adhan-MIT.txt`) | Compared to the original: 0 differences ≥ 1 s. |
| Fonts | Cairo (OFL), KFGQPC Hafs | `licenses/` | |

Evaluated but **not used**: AlAdhan API, Quran Foundation API, Sunnah.com API (all need network; the app is offline-first). No translations, tafsir or audio are shipped.

Rebuild data: `python3 -I tools/build_data.py <hafs.json> <hadith-api checkout>`.
