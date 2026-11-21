# Child Penalties – code

Code for the project on child penalties of self-employed and employed parents in Germany
(project title: *Die Auswirkungen deutscher Steuer-, Gebühren- und Sozialversicherungssysteme auf das Verhalten der Steuerzahler*).

The repository has one pipeline per data source:

| Folder | Data | Language | Where it runs |
|---|---|---|---|
| `regional_data/` | Public regional statistics (Regionalstatistik, Destatis, BBSR, BKG) | R, Stata | Own computer |
| `tpp/` | Taxpayer Panel (TPP) 2001–2018 + the regional data from `regional_data/` | Stata (plots in R) | Research data centre (remote execution) |
| `mikrozensus/` | Mikrozensus 2018, Remote SUF | Stata | Research data centre (remote access) |

**No microdata, results or local paths are in this repository.** Every pipeline reads its paths from a
local `config.do` / `config.R` that you create from the template in the same folder. These files, all
data formats (`.dta`, `.csv`, `.xlsx`, …) and all outputs (`.log`, `.pdf`, `.png`) are listed in
`.gitignore`.

---

## Repository structure

```
child-penalties/
├── README.md
├── .gitignore
├── regional_data/
│   ├── config_template.R            -> copy to config.R
│   ├── config_template.do           -> copy to config.do
│   ├── 01_build_hebesaetze.R        yearly Hebesatz files -> hebesätze.xlsx
│   ├── 02_build_regional_data.R     all regional tables -> gemeindecharakteristika.csv, kreis_2020.csv
│   ├── 03_regional_crosswalk.do     Gemeinde/Kreis crosswalk 2000-2020 (BBSR Umsteigeschlüssel)
│   └── 04_check_cc_coverage.R       childcare coverage, treatment definition, maps and balance figures
├── tpp/
│   ├── config_template.do           -> copy to config.do
│   ├── 00_master.do                 runs everything (switches for each part)
│   ├── 01_prepare_tpp_2018_Vollerhebung.do
│   ├── 02_sample_restrictions.do
│   ├── 02b_merge_ext_merkmale.do    (called with p5 and p4)
│   ├── 02c_regsample_variables.do
│   ├── 02d_sample_predicted_work.do
│   ├── 03_child_penalties.do  …  03e_child_penalties_se_entry.do
│   ├── 04_descriptives.do, 04b_descriptives_birthcount_income.do
│   ├── 05_spouses.do
│   ├── 06a_compute_weights.do, 06b_child_penalties_reweighted.do
│   ├── 07_cc_create_regression_sample.do (called with p5 and p4), 07b_cc_regressions_rollout.do
│   ├── 08_cc_kleven.do, 08b_cc_kleven_plots.do
│   └── R_plots/                     figures from the RELEASED Excel results (config_template.R -> config.R)
└── mikrozensus/
    ├── config_template.do           -> copy to config.do
    ├── 0_master.do                  runs everything (switches)
    ├── 0a_programs.do
    └── 1_prep.do … 5_reweighting_selfemployed.do
```

---

## One clean run

### Software

* **Stata 18.5** (set in `tpp/00_master.do`; older versions probably work) with the user-written
  commands `ereplace`, `egenmore` and `coefplot`:
  `ssc install ereplace`, `ssc install egenmore`, `ssc install coefplot`.
* **R** (≥ 4.2) with `readxl`, `openxlsx`, `writexl`, `zip`, `data.table`, `ggplot2`, `sf`,
  `ggpattern`, `pacman`.

### Step 1 – Regional data (own computer)

1. Download the public raw data (see *Data* below) into one data folder with the sub-folders
   `Regionaldaten/BBSR`, `Regionaldaten/Regionalstatistik` (incl. `hebesaetze_rohdaten/`),
   `Regionaldaten/vg250_2020` and the file `Regionaldaten/variablenliste.xlsx`.
2. In `regional_data/`: copy `config_template.R` to `config.R` and `config_template.do` to
   `config.do`, fill in the folders.
3. With `regional_data/` as working directory run, in this order:
   `01_build_hebesaetze.R` → `02_build_regional_data.R` → `03_regional_crosswalk.do` →
   `04_check_cc_coverage.R`.
4. `02_build_regional_data.R` writes `gemeindecharakteristika.csv` and `kreis_2020.csv` to
   `clean_dir`. These two files are the external data that the TPP pipeline merges in `02b`; they have
   to be sent to the data centre (folder `$extpfad` in `tpp/config.do`).

### Step 2 – TPP (at the research data centre)

1. In `tpp/`: copy `config_template.do` to `config.do` and fill in the paths and the file name of
   the TPP extract.
2. Set the working directory to the `tpp` folder and run `00_master.do`. With all switches on (default)
   the run goes from the original extract to all results:

| Part | Do-file | Main output (all in `$outputpfad`) | Release check |
|---|---|---|---|
| A | `01`, `02`, `02b` (p5, p4), `02c`, `02d` | intermediate data sets in `$arbeitsdatenpfad` | no |
| B | `03_child_penalties` | `rel_gap_<sample>`, `rel_gap_married_<sample>`, `rel_gap_single_<sample>` | yes |
| B | `03a_child_penalties_years` | `04_06_rel_gap_*`, `07_10_rel_gap_*`, `11_13_rel_gap_*` | yes |
| B | `03b_child_penalties_twoyearsbefore` | `rel_gap_DPreLaborInc2`, `rel_gap_DPreEntrInc2` | yes |
| B | `03c_child_penalties_incsplit` | `incsplit_*` | yes |
| B | `03d_child_penalties_ext_margin` | `ext_*`, `int_*` (extensive margin, stayers) | yes |
| B | `03e_child_penalties_se_entry` | `ext_se_descr.xlsx`, `ext_se_rel_gap_<group>` | yes |
| B | `04_descriptives` | `birthcount2`, `cum_shares`, `morebirths`, `hist_income_by_source.xlsx` | yes |
| B | `04b_descriptives_birthcount_income` | `birthcount.xlsx`, `income.xlsx` | yes |
| B | `05_spouses` | `<SEwoman/EMPLwoman>_<…>men_<sample>`, `<SEman/EMPLman>_<…>women_<sample>` | yes |
| B | `06a` + `06b_child_penalties_reweighted` | `weighted_rel_gap_*` | yes (06b) |
| C | `07` + `07b` (p5) | folder `balanced_5/`: `event_years`, `transition_mean*`, `reg_levels`, `reg_did_relative`, `reg_relrollout`, PDFs | yes |
| C | `07` + `07b` (p4) | folder `balanced_4/`: same files | yes |
| C | `08_cc_kleven` | `cc_kleven_<sample>.xlsx` | yes |
| C | `08b_cc_kleven_plots` | `plots_childcare/*.pdf` (plots of 08) | no |

The exact file lists are in the header of every do-file (sections *OUTPUT DATA* and
*OUTPUT FOR RELEASE*). The order of the parts matters; see the header of `00_master.do`.
Set `CLEANUP = 1` in `00_master.do` to delete the large intermediate data sets at the end.

### Step 3 – Figures from the released TPP results (own computer)

In `tpp/R_plots/`: copy `config_template.R` to `config.R`, set `results_dir` to the folder with the
released Excel files and `plots_dir` to a folder for the figures, then run the scripts with
`tpp/R_plots/` as working directory:

| Script | Needs | Figures |
|---|---|---|
| `plots_gaps_penalties.R` | `rel_gap_*` (03) | `plots_gaps/gap_*.pdf` |
| `plots_gender_gaps.R` | `rel_gap_*` (03) | `plots_gaps/gendergap_*.pdf` |
| `plots_spouses.R` | spouse files (05) | `plots_gaps/spouses_*.pdf` |
| `plots_birth_shares.R` | `birthcount.xlsx` (04b) | `plots_birth_shares/*.pdf` |
| `plots_sectors_freie_berufe.R` | public Destatis tables (typed into the script, with source) | `plots_sectors/*.pdf` |

### Step 4 – Mikrozensus (at the research data centre)

In `mikrozensus/`: copy `config_template.do` to `config.do`, fill in the paths, set the working
directory to the `mikrozensus` folder and run `0_master.do`. Results: `$exp/mz_*.xlsx` and the log
file (all for the release check).

---

## Data (not in the repository)

* **Taxpayer Panel (TPP) 2001–2018**, special extract 2026 (incl. municipality code AGS), via the
  research data centres of the Statistical Offices (remote execution). Only `01_prepare_tpp_2018_Vollerhebung.do`
  reads the original data.
* **Mikrozensus 2018, Remote SUF**, via the research data centres of the Statistical Offices.
* **Regional data (public):**
  * Regionaldatenbank Deutschland (GENESIS) tables, e.g. 12411-02-03-4, 12711-01-03-4, 13111-04-02-4,
    21111-02-06-4, 22543-01-02-4, 52111-02-01-4, 71231-01-02-4, 82000-01-01-4 (full list in
    `02_build_regional_data.R`, PART 5)
  * Destatis, Kindertagesbetreuung 2006 (Kita-Einrichtungen und Tagespflege)
  * Statistische Ämter des Bundes und der Länder, *Hebesätze der Realsteuern* 2003–2020
  * BBSR Umsteigeschlüssel (Gemeinden and Kreise) and siedlungsstrukturelle Kreistypen 2018
  * BKG VG250 shapefiles, status 31.12.2020

---

## Known issues (documented in the do-file headers)

These are kept so that the results are reproduced:

* `02`: `DMarried_pre2/1`, `DSingle_pre2/1` and `DMearnsmore` use `event_time == 8/9` before the
  shift by +10.
* `02`: `d_Fmainbusi` / `d_Fmainselfemp` (and male versions) are always 0; corrected in `02c`.
* `03d` resets `d_Mmainlabor` / `d_Mmainentr` from `Mmainincome` (not done in `02`).
* `01`: `bl` / `DWest` come from the AGS, which exists only from 2012; earlier years use the first
  observed AGS.

The pipeline has not yet been run end to end in this form. For a first run at the data centre, run the
data preparation part alone (`PREP`, `SAMPLE`, `EXT`, `REGSAMPLE` = 1, everything else 0) and check the log.
