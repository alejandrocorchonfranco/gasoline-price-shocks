# Do Voters Punish Gasoline Price Shocks?
### Evidence from U.S. House Elections, 1980–2024
**Alejandro Corchón Franco**, Universitat Pompeu Fabra

Nationally, the president's party does worse in House elections when gasoline is expensive (about −1.9 points per dollar). If household cost drove this, the loss should be larger where fuel takes more of household income. Across states, that gradient does not appear.

## Replication

```bash
Rscript code/R/00_run_all.R
```

```bash
latexmk -pdf -jobname=paper -outdir=output output/.tex
```

Run both from the repository root. No API keys are needed. R packages: `code/R/PACKAGE_VERSIONS.txt`.

## Structure

| Path | Content |
|---|---|
| `code/R/` | Pipeline: data (00–06), estimation (07–10), tables and figures (11–12) |
| `data/raw/` | Source files, each with URL, date and SHA-256 in `SOURCE.txt` |
| `data/clean/`, `data/CODEBOOK.md` | Analysis files and variable definitions |
| `output/.tex`, `output/paper.pdf` | Paper |
| `output/tables/`, `output/macros*.tex` | Every table and number quoted in the text |
| `revision/` | Reviews, analysis plan, validation, response, reference check |
| `code/legacy/` | Code and data of the rejected version. Not used |
