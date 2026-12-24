# Academic website

Built with [Quarto](https://quarto.org). Quarto ships with Positron and RStudio.

## Update publications
0. Once only: import the current `publications.bib` into a Zotero collection called "My publications".
1. Add new papers to that collection by DOI, then export it as BibTeX over `publications.bib`.
2. Run `quarto render`.
3. Commit and push, including the `_site` folder.

## Publication filters
Add a row to `topics.csv` for each new paper: its DOI and one topic. A new topic name gets its own button.
Colours are in `theme.scss` (light) and `theme-dark.scss` (dark).

## Code and data buttons
Add a row to `links.csv`: the paper's DOI, the button label and the address.

## Preview while editing
`quarto preview`
