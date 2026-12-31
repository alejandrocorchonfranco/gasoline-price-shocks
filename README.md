# Do Voters Punish Gasoline Price Shocks?
### Evidence from U.S. House Elections, 1980–2024
**Alejandro Corchón Franco**, Universitat Pompeu Fabra

The president's party loses about 1.9 points of the House vote per extra dollar in the price of gasoline. The estimate is almost the same in midterm and presidential years. The penalty is not larger in states where fuel takes more of household income.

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
| `code/R/` | Pipeline: data (00–06), estimation (07–10), tables and figures (11–13) |
| `data/raw/` | Source files, each with URL, date and SHA-256 in `SOURCE.txt` |
| `data/clean/`, `data/CODEBOOK.md` | Analysis files and variable definitions |
| `output/.tex`, `output/paper.pdf` | Paper |
| `output/tables/`, `output/macros*.tex` | Every table and number quoted in the text |
| `output/version_pocketbook/` | Alternative version, focused on the pocketbook mechanism |
| `revision/` | Reviews, analysis plan, validation, response, reference check |
| `code/legacy/` | Code and data of the rejected version. Not used |
