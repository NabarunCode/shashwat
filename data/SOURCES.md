# Sources and licences

Every text in `data/` and where it came from. Rule from CLAUDE.md: Sanskrit,
the app's own translation, and public-domain texts only. In India a literary
work is protected for the author's life plus 60 years.

## Used

| Id | Text | Where from | Licence |
|---|---|---|---|
| `sa-gitasupersite` | Bhagavad Gita, Sanskrit, Devanagari, 701 verses (700 + 13.0) | Gita Supersite, IIT Kanpur, through the Hugging Face dump [yashnbx/gita_supersite_dump](https://huggingface.co/datasets/yashnbx/gita_supersite_dump) (column `script-dv`). Snapshot: `raw/gitasupersite_devanagari.json`, taken 7 Dec 2026. | The text is ancient and in the public domain. We took only the Sanskrit column, none of the commentaries or translations in that dump. |
| (generated) | Bengali script and IAST | Produced by this project from the Devanagari with [indic_transliteration](https://pypi.org/project/indic-transliteration/) (MIT), plus Bengali rules: khanda-ta (ৎ) and য় between vowels. | Ours, CC0. |
| `corrected` | 10 typo fixes and one line moved (1.20/1.21) | Found by a full cross-check against [vedicscriptures/bhagavad-gita-data](https://github.com/vedicscriptures/bhagavad-gita-data) and checked against the standard reading. Listed with reasons in `tools/dataset/build_dataset.py` (`CORRECTIONS`). | Ours, CC0. |
| `en-shashwat` | Shashwat's own English (Faithful and Plain), written from the Sanskrit by Claude for this project. Other translations may be read to understand a verse but are never copied or reworded. | `translations/en_shashwat.json` | Ours, CC0. Draft until reviewed by the named Sanskrit scholar. |
| `en-besant` | Annie Besant, *The Bhagavad-Gita*, 4th edition (G. A. Natesan & Co., Madras, November 1922), English, verse by verse | [Wikisource transcription](https://en.wikisource.org/wiki/Bhagavad-Gita_(Besant_4th)), via the export files in [iddev5/bhagavad-gita-besant](https://github.com/iddev5/bhagavad-gita-besant) (0BSD). Snapshot: `raw/besant/`. We parse it ourselves by the verse numbers printed in the Sanskrit, because that repo's own `gita.json` numbers verses by position and drifts in chapters 10, 11 and 18. | Public domain: published in 1922 (before 1929, so public domain in the US) and Besant died in 1933 (public domain in India since 1994). Wikisource's transcription adds no new copyright. Footnotes left out. |
| `en-arnold` | Sir Edwin Arnold, *The Song Celestial* (1885), English verse | Project Gutenberg eBook #2388, from the [GITenberg mirror](https://github.com/GITenberg/The-Song-Celestial--Or-Bhagavad-G-t---from-the-Mah-bh-rata---13-Being-a-discourse-between-Arju__2388). Snapshot: `raw/gutenberg_2388_arnold.txt`. | Public domain everywhere (Arnold died 1904). The Gutenberg header and licence are kept in the raw file; the app shows only the poem, so no Gutenberg trademark is used. |
| `app-names` | English chapter names | Written for this app. | Ours, CC0. |

## Second source (checking only, not shipped)

[vedicscriptures/bhagavad-gita-data](https://github.com/vedicscriptures/bhagavad-gita-data):
`tools/dataset/check_dataset.py` fetches its Sanskrit for all 701 verses and
compares letter by letter after normalising spelling (anusvara versus nasal,
avagraha, punctuation). Result on 7 Dec 2026: 700 + 1 verses compared, speakers
agree, 17 verses still differ; each is listed in `ACCEPTED_DIFFERENCES` with
the reason (typos in the second source, or known edition variants). Two need
the scholar: 14.23 (इत्येव or इत्येवं) and 18.68 (य इमं or य इदं).

Besant check: `check_dataset.py` compares the Sanskrit that Besant prints above
each English verse with our Sanskrit. All 701 match (697 at 95% or better; the
rest differ only in spelling), so each English verse sits under the right
Sanskrit. Besant splits 1.20/1.21 like the Gita Supersite; we moved the same
clause in her English to keep the Gita Press split.

## Wanted but not included yet

| Text | Status |
|---|---|
| K. T. Telang, *The Bhagavadgîtâ* (Sacred Books of the East vol. 8, 1882) | Public domain (Telang died 1893). The text exists on sacred-texts.com, Wikisource and archive.org, but none of those sites could be reached from the build machine. Also, Telang wrote continuous prose without verse numbers, so it would need to be matched to verses by hand. |

## Excluded on purpose

| Text | Why |
|---|---|
| Swami Sivananda's translation | He died in 1963, so the Indian term ended on 1 Jan 2024. But the edition's first publication date and its status in the US (where foreign works can stay protected for 95 years from publication) could not be confirmed, and the app ships worldwide. Not used. |
| Word meanings and transliteration in the gita/gita dataset | The `word_meanings` and spelling style match the modern holy-bhagavad-gita.org (JKYog) edition, which is copyrighted. Not used. |
| All modern translations and commentaries (BBT, Gita Press, Chinmaya, JKYog, Ramsukhdas, Gambirananda, Purohit Swami and others) | Copyrighted; the project does not use them or ask for permission. |
| vedicscriptures text | Used only to check; its own licence is not stated, so nothing from it is shipped. |
