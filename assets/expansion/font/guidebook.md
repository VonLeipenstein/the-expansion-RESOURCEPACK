# Guidebook border

`blue_book.png` is the original 146 x 180 blue border from BookBorders.zip.
`blue_book_overlay.png` packs its pixels into two 130 x 180 font cells without
rescaling: the first contains source columns 16..145; the second contains
columns 0..15 followed by transparent padding.

Each guidebook page begins with an empty root component and a white component
using `expansion:guidebook` with text `\uE002\uE000\uE003\uE001`.
Keep the border component non-bold and non-italic, with `shadow_color: 0`.

Minecraft wraps book text at 114 pixels. A single 147-pixel border glyph after
a negative space wraps onto another line before its return spacing is read.
The two-cell layout draws the right part first as the first nonempty glyph
(advance 131), moves left by 147, draws the left part (advance 17), then moves
left by 1. This places the border 16 pixels left of the text origin and restores
the cursor exactly: `131 - 147 + 17 - 1 = 0`. Its ascent of 36 aligns the top
with the vanilla book. Normal page text and hover text use their existing fonts.
