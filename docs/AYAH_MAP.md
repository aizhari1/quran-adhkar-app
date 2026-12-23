# The ayah map

The mushaf pages are printed images, so a tap has nothing to read. This map is
what the tap reads.

## What it holds

For each of the 604 pages: the vertical band of every printed line, measured
from the page image's own ink rows, and the ayahs that line carries, in order.
No horizontal boundary is stored, because none is measured.

## What a tap does

- A line that carries one ayah answers with that ayah, and the actions sheet
  opens: play from here, tafsir, copy, share.
- A line that carries several ayahs does not pick one. It shows them, two or
  three at most, and the reader chooses. A wrong ayah is worse than a short
  choice.

Coverage, from `test/ayah_map_test.dart` on this data:

- 604 of 604 pages answer, 8,820 lines, 6,236 ayahs, none missing.
- 2,839 ayahs answer alone from at least one of their lines; the other 3,397
  share every line they sit on and are reached through the choice.
- 16,432 line edges checked: a tap just above an edge answers the line above,
  just below answers the line below.

## Where the data comes from

The line and word data is QUL's page data for this edition (KFGQPC Madinah V4,
1441H print, 15 lines a page), published under CC BY 4.0. The credit line is
shown in the app's about/credits screen and in the README:

«KFGQPC V4 layout (1441H print) — QUL, CC BY 4.0»

The bands themselves are measured from the app's own page images
(`assets/mushaf/pNNN.webp`), not from the data file.
