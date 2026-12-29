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
| Shape | Rows 8, example box 14, popup 28, buttons fully round. |
| Popup | Always black, to match the notch. The example looks like a prompt box, and its round button copies it. |
| Search | The same black shape with a text field. Only the chosen word is open. The others are one line each. |

## Motion

| Moment | Values |
|---|---|
| Popup opens | Spring, 0.42 s, damping 0.8 (one tiny overshoot) |
| Rows appear | 0.28 s fade with an 8 pt slide, 0.04 s apart |
| Search results change | The black shape follows with a spring of 0.25 s and no bounce. The text does not move. |
| Popup closes | Text fades in 0.14 s, then a spring of 0.4 s with no bounce |
| Reduce Motion is on | A 0.2 s fade and nothing else |
