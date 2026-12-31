# Design

The look mixes two apps. The calm, dark structure is inspired by Codex. The glossy blue pill is inspired by HeyClicky. Only general style values were studied; no code, logos or artwork were copied.

All values live in `Sources/Vocabmaxxing/Design.swift`.

| Part | Rule |
|---|---|
| Color | Greys are one black or white at different strengths: 100%, 65%, 8%. No separate grey for text. |
| Surfaces | The sidebar is a little darker than the main area. Lines are 8% and 1 px. |
| Glossy pill | The one rich detail. Only for the topic tag and the main button, with black text. |
| Warning | A soft red, only for a shortcut that can't be used. |
| Type | The system font at 400 and 500. Sizes: 24, 16, 14, 13, 11. The big word has slightly tight letters. |
| Shape | Small pictures 6, rows 8, example box and big picture 14, popup 28, buttons fully round. |
| Picture | Always 3:2 with a 12% white edge. Before is on the left, after on the right, with a 2 px white line between them. The labels are white on 60% black, so they can be read on any picture. |
| Seen button | A quiet grey pill, so it never competes with the word. It is wide enough for both of its texts, so nothing moves. |
| Popup | Always black, to match the notch. The example looks like a prompt box, and its round button copies it. |
| Search | The same black shape with a text field. The list is on the left, with small pictures, and the chosen word is on the right. Families have a grey title with their size. Before you type, five examples show what you can ask. |

## Motion

| Moment | Values |
|---|---|
| Popup opens | Spring, 0.42 s, damping 0.8 (one tiny overshoot) |
| Rows appear | 0.28 s fade with an 8 pt slide, 0.04 s apart |
| Search results change | The black shape follows with a spring of 0.25 s and no bounce. The text does not move. |
| Picture opens | The line slides from the right edge to the middle in 0.7 s, after 0.35 s, so the eye catches what changes |
| Mouse on a picture | The line follows the mouse with no delay, and goes back in 0.3 s |
| Mouse on a word in search | Opens after 0.07 s, so words you only pass don't open |
| Popup closes | Text fades in 0.14 s, then a spring of 0.4 s with no bounce |
| Reduce Motion is on | A 0.2 s fade and nothing else |
