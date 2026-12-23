# CV Builder Design Spec

Source: [Figma - CV Builder Design](https://www.figma.com/design/KodTutAUVlvTOUu3lpCv3D/Untitled?node-id=2185-365)

This spec summarizes the top-level frames and visible styling on the **CV Builder Design** page. Frame names and dimensions come from Figma metadata. Colors and typography choices were read from the rendered page screenshot. Radius values are visual estimates because the metadata response did not include corner-radius properties.

Auth screens are optional/deferred; AI Tools = offline Smart Phrase Bank

## Screens

All frames are 390 px wide. Heights are Figma frame dimensions.

| Screen / frame | Node | Size |
| --- | --- | --- |
| Onboarding | `2185:557` | 390 x 844 |
| Sign In | `2289:2` | 390 x 840 |
| Sign up | `2289:59` | 390 x 884 |
| Home | `2185:454` | 390 x 844 |
| User Details | `2185:366` | 390 x 951 |
| Template Selection | `2268:147` | 390 x 884 |
| Preview | `2204:286` | 390 x 890 |
| Editing | `2289:126` | 390 x 971 |
| Export | `2204:656` | 390 x 884 |
| AI Tools | `2206:987` | 390 x 884 |
| Profile | `2206:1181` | 390 x 884 |

## Colors

Hex values are sampled from flat areas of the rendered design. `#0066FF` is the Figma canvas background, not an app color.

| Use | Color |
| --- | --- |
| App background | `#0E1514` |
| Surface | `#172220` |
| Raised cards / input surfaces | `#1F2D2B` |
| Primary action / active control | `#2DD4BF` |
| Additional teal accent shown in the color picker | `#0E9488` |
| Primary text | `#F2F7F6` |
| Secondary text | `#C5C8C7` |
| AI / highlight accent | `#FF7A66` |
| Other color-picker choices | `#E05A47`, `#1E3A5F`, `#374151`, `#1B4D3E` |
| Resume page | `#FFFFFF` |

## Typography

The Font screen shows these CV font choices:

- Heading: Plus Jakarta Sans, Inter, DM Sans, Lora, Playfair Display. **Lora is selected** in the screenshot.
- Body: Inter, Roboto, Source Sans. **Inter is selected** in the screenshot.

These are the CV typography controls; the Figma metadata did not expose the font family used by the app chrome.

## Border radii

The screenshot shows rounded cards and fields, plus capsule-shaped primary buttons. Approximate visual guidance:

- Cards and input fields: about 12-16 px.
- Primary action buttons and compact chips: capsule/full-round ends.

Exact numeric corner radii were not available in the returned Figma metadata; verify them in Figma before treating these estimates as implementation tokens.

## Spacing and layout

Observed in the frame geometry, particularly the Profile screen:

- 20 px horizontal screen inset (`390` px screen width with `350` px content groups).
- 16 px inner padding for list rows.
- 12 px gap between a 24 px icon and its label.
- 24 px gap from section heading to its grouped card.
- 20 px gap between grouped sections.
- 4 px heading text inset within its section.

Use these as observed layout values, not a complete spacing-token system; the Figma metadata did not expose named spacing variables.