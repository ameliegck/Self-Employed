********************************************************************************************************************
*** Child Penalties: Merge external regional characteristics (Regionalstatistik, BBSR, Destatis)
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018 + external regional data 2002-2020
*** Do-file:           02b_merge_ext_merkmale.do
*** Created:           24 November 2026
*** Last updated:      10 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Merges the external regional characteristics to the regression sample built in 02_sample_restrictions.do.
***   The external data come as two csv files, both with one row per Gemeinde (ef7 = AGS) and year:
***   - kreis_2020.csv: Kreis of the Gemeinde in 2020 (kreis_2020, territorial status 2020)
***   - gemeindecharakteristika.csv: regional characteristics
***   Almost all characteristics are on KREIS level: in regional_data/02_build_regional_data.R they are aggregated to the Kreise at
***   territorial status 2020, so they are identical for all Gemeinden of one kreis_2020 in a year (checked).
***   They are therefore merged on kreis_2020 x Jahr. Only the Hebesaetze (heb_grst_a, heb_grst_b, heb_gewst)
***   differ between Gemeinden and are merged on Gemeinde (AGS) x Jahr.
***
***   Merge steps:
***   1. kreis_2020 via the Gemeinde (AGS). Each AGS belongs to exactly one kreis_2020 in all years (checked),
***      so this step does not need the year. This also works for the years before 2012, in which the AGS is
***      filled backwards with the first observed AGS (ags_filled).
***   2. Hebesaetze via Gemeinde (AGS) x Jahr.
***   3. All other characteristics via kreis_2020 x Jahr.
***   kreis_2020 (and not kreis from 01) is used for step 3, because kreis is the Kreis at the status of the
***   respective year and changes with Kreis reforms, while the external data are on the status of 2020.
***
*** STRUCTURE
***   a) Settings (path of the csv files)
***   b) Prepare the external data: (1) Gemeinde -> kreis_2020, (2) Gemeinde-level data, (3) Kreis-level data
***   c) Merge to the regression sample
***   d) Labels
***   e) Save
***
*** CALL
***   do 02b_merge_ext_merkmale.do p5   -> panel balanced t-2 to t+5 (5 years after birth)
***   do 02b_merge_ext_merkmale.do p4   -> panel balanced t-2 to t+4 (4 years after birth)
***
*** INPUT DATA
***   p5: $arbeitsdatenpfad/reg_sample_balanced_ags.dta        (from 02_sample_restrictions.do)
***   p4: $arbeitsdatenpfad/reg_sample_balanced_p4_ags.dta     (from 02_sample_restrictions.do)
***   $extpfad/kreis_2020.csv                                     (external data, see section a)
***   $extpfad/gemeindecharakteristika.csv                        (external data, see section a)
***
*** OUTPUT DATA
***   p5: $arbeitsdatenpfad/reg_sample_balanced_ags_ext.dta    (used in 07_cc_create_regression_sample.do p5)
***   p4: $arbeitsdatenpfad/reg_sample_balanced_ags_ext_p4.dta (used in 07_cc_create_regression_sample.do p4)
***
*** VARIABLES USED (created in earlier do-files or raw data)
***   Variable               Description                                                                Source
***   ags_filled             AGS, filled backwards with first observed AGS (8-digit string)             01_prepare_tpp_2018_Vollerhebung
***   Jahr                   Tax year                                                                   01_prepare_tpp_2018_Vollerhebung
***   event_time             Years relative to birth of 1st child (+10, birth = 10)                     02_sample_restrictions
***   ef7, jahr, kreis_2020  AGS, year, Kreis at status 2020                                            kreis_2020.csv
***   all variables below    see section d                                                              gemeindecharakteristika.csv
***
*** VARIABLES GENERATED IN THIS FILE (merged from the external data)
***   kreis_2020                                Kreis at territorial status 2020 (5-digit string)
***   heb_grst_a heb_grst_b heb_gewst           Hebesaetze (Gemeinde level)
***   flaeche_01 ... bip_pc                     Kreis characteristics (Kreis status 2020), see labels in section d
********************************************************************************************************************


********************************************************************************************************************
*** Panel (argument p5 or p4): input and output file names

args panel
if "`panel'" == "p5" {
	local infile  "reg_sample_balanced_ags"
	local outfile "reg_sample_balanced_ags_ext"
}
else if "`panel'" == "p4" {
	local infile  "reg_sample_balanced_p4_ags"
	local outfile "reg_sample_balanced_ags_ext_p4"
}
else {
	di as error "02b_merge_ext_merkmale.do: argument must be p5 or p4"
	exit 198
}


********************************************************************************************************************
*** Prepare the external data

*** (1) Gemeinde -> Kreis at status 2020 (one kreis_2020 per AGS, the same in all years)
* All columns are read as strings, so the leading zeros of the codes are kept
import delimited using "$extpfad/kreis_2020.csv", clear varnames(1) stringcols(_all) encoding("utf-8")
keep ef7 kreis_2020
duplicates drop
isid ef7								// check: exactly one kreis_2020 per AGS
rename ef7 ags_filled					// same name as in the TPP data
tempfile gem_kreis2020
save `gem_kreis2020'

*** (2) Gemeinde-level data: Hebesaetze (merged on AGS x year)
* ef7 (column 1) and kreis (column 3) are read as strings to keep the leading zeros
import delimited using "$extpfad/gemeindecharakteristika.csv", clear varnames(1) stringcols(1 3) encoding("utf-8")
rename ef7 ags_filled
rename jahr Jahr
drop kreis								// Kreis at the status of each year; not needed (kreis_2020 is used)

preserve
	keep ags_filled Jahr heb_grst_a heb_grst_b heb_gewst
	isid ags_filled Jahr				// check: one row per AGS and year
	tempfile gem_merkmale
	save `gem_merkmale'
restore

*** (3) Kreis-level data: all other characteristics (merged on kreis_2020 x year)
drop heb_grst_a heb_grst_b heb_gewst
merge m:1 ags_filled using `gem_kreis2020', assert(match) nogen

* The values are identical for all Gemeinden of one kreis_2020 in a year. Check this for population:
bysort kreis_2020 Jahr (pop): assert pop[1] == pop[_N]

* Keep one row per kreis_2020 and year (first non-missing value; all Gemeinden have the same value)
collapse (firstnm) flaeche_01-bip_pc, by(kreis_2020 Jahr)
isid kreis_2020 Jahr					// check: one row per Kreis and year
tempfile kreis_merkmale
save `kreis_merkmale'


********************************************************************************************************************
*** c. Merge to the regression sample

use "$arbeitsdatenpfad/`infile'.dta", clear

*** Step 1: kreis_2020 via the Gemeinde (AGS), independent of the year
merge m:1 ags_filled using `gem_kreis2020', keep(master match) gen(merge_kreis2020)

*** Step 2: Hebesaetze via Gemeinde (AGS) x year
merge m:1 ags_filled Jahr using `gem_merkmale', keep(master match) gen(merge_gemeinde)

*** Step 3: Kreis characteristics via kreis_2020 x year
merge m:1 kreis_2020 Jahr using `kreis_merkmale', keep(master match) gen(merge_kreis)

*** Merge results by year (3 = matched, 1 = not matched)
tab Jahr merge_kreis2020, m
tab Jahr merge_gemeinde, m
tab Jahr merge_kreis, m

*** Observations without AGS cannot be matched
count if ags_filled == ""

drop merge_kreis2020 merge_gemeinde merge_kreis


********************************************************************************************************************
*** d. Labels (descriptions from variablenliste.xlsx / 02_build_regional_data.R)

*** Gemeinde level
label variable kreis_2020	"Kreisschlüssel Gebietsstand 2020"
label variable heb_grst_a	"Hebesatz Grundsteuer A (Gemeinde)"
label variable heb_grst_b	"Hebesatz Grundsteuer B (Gemeinde)"
label variable heb_gewst	"Hebesatz Gewerbesteuer (Gemeinde)"

*** Kreis level (Gebietsstand 2020)
label variable flaeche_01	"Gebietsfläche in qkm (Kreis)"
label variable kids_03		"Kinder unter 3 Jahren (Kreis)"
label variable kids_36		"Kinder 3-6 Jahre (Kreis)"
label variable kids_610		"Kinder 6-10 Jahre (Kreis)"
label variable bev_w1865	"Frauen im erwerbsfähigen Alter (Kreis)"
label variable sh_fem_2040	"Anteil Frauen an Bevölkerung 20-40 (Kreis)"
label variable bev_w65p		"Frauen 65+ (Kreis)"
label variable bev_w2040	"Frauen 20-40 (Kreis)"
label variable pop			"Bevölkerung (Kreis)"
label variable births		"Lebendgeborene (Kreis)"
label variable in_gem_1850	"Zuzüge über Gemeindegrenzen, 18-50 J. (Kreis)"
label variable out_gem_1850	"Fortzüge über Gemeindegrenzen, 18-50 J. (Kreis)"
label variable in_kr_1850	"Zuzüge über Kreisgrenzen, 18-50 J. (Kreis)"
label variable out_kr_1850	"Fortzüge über Kreisgrenzen, 18-50 J. (Kreis)"
label variable sh_fem_ptime	"Anteil Teilzeit an SV-besch. Frauen, Wohnort (Kreis)"
label variable sh_fem_acad	"Anteil Akademiker an SV-Beschäftigten (Kreis)"
label variable sh_foreign	"Anteil Ausländer an SV-Beschäftigten, Wohnort (Kreis)"
label variable unemployed	"Arbeitslose (Kreis)"
label variable svb_w		"SV-Beschäftigte Frauen am Wohnort (Kreis)"
label variable no_cc_03		"Kinder unter 3 in Betreuung (Kreis)"
label variable no_cc_03_gt	"Kinder unter 3 in Ganztagsbetreuung, 7+ Std. (Kreis)"
label variable no_cc_36		"Kinder 3-6 in Betreuung (Kreis)"
label variable cc_rate_03	"Betreuungsquote unter 3 Jahren (Kreis)"
label variable cc_rate_36	"Betreuungsquote 3-6 Jahre (Kreis)"
label variable urban		"Städtischer Kreis (BBSR Kreistyp 1/2)"
label variable etw_01		"Erwerbstätige insgesamt, 1000 (Kreis)"
label variable etw_02		"Erwerbstätige Land-/Forstwirtschaft (A), 1000 (Kreis)"
label variable etw_03		"Erwerbstätige Prod. Gewerbe ohne Bau (B-E), 1000 (Kreis)"
label variable etw_04		"Erwerbstätige Verarbeitendes Gewerbe (C), 1000 (Kreis)"
label variable etw_05		"Erwerbstätige Baugewerbe (F), 1000 (Kreis)"
label variable etw_06		"Erwerbstätige Handel, Verkehr, Gastgew., IuK (G-J), 1000 (Kreis)"
label variable etw_07		"Erwerbstätige Finanz-/Unternehmensdienstl. (K-N), 1000 (Kreis)"
label variable etw_08		"Erwerbstätige öff./sonst. Dienstl. (O-T), 1000 (Kreis)"
label variable arbn_01		"Arbeitnehmer insgesamt, 1000 (Kreis)"
label variable arbn_02		"Arbeitnehmer Land-/Forstwirtschaft (A), 1000 (Kreis)"
label variable arbn_03		"Arbeitnehmer Prod. Gewerbe ohne Bau (B-E), 1000 (Kreis)"
label variable arbn_04		"Arbeitnehmer Verarbeitendes Gewerbe (C), 1000 (Kreis)"
label variable arbn_05		"Arbeitnehmer Baugewerbe (F), 1000 (Kreis)"
label variable arbn_06		"Arbeitnehmer Handel, Verkehr, Gastgew., IuK (G-J), 1000 (Kreis)"
label variable arbn_07		"Arbeitnehmer Finanz-/Unternehmensdienstl. (K-N), 1000 (Kreis)"
label variable arbn_08		"Arbeitnehmer öff./sonst. Dienstl. (O-T), 1000 (Kreis)"
label variable selbst_01	"Selbstständige insgesamt, 1000 (Kreis)"
label variable selbst_02	"Selbstständige Land-/Forstwirtschaft (A), 1000 (Kreis)"
label variable selbst_03	"Selbstständige Prod. Gewerbe ohne Bau (B-E), 1000 (Kreis)"
label variable selbst_04	"Selbstständige Verarbeitendes Gewerbe (C), 1000 (Kreis)"
label variable selbst_05	"Selbstständige Baugewerbe (F), 1000 (Kreis)"
label variable selbst_06	"Selbstständige Handel, Verkehr, Gastgew., IuK (G-J), 1000 (Kreis)"
label variable selbst_07	"Selbstständige Finanz-/Unternehmensdienstl. (K-N), 1000 (Kreis)"
label variable selbst_08	"Selbstständige öff./sonst. Dienstl. (O-T), 1000 (Kreis)"
label variable turnout		"Wahlbeteiligung Bundestagswahl in % (Kreis)"
label variable sh_cdu		"Zweitstimmenanteil CDU/CSU (Kreis)"
label variable empl_paed	"Kita: pädagogisches, Leitungs- und Verwaltungspersonal (Kreis)"
label variable tagespfl		"Kindertagespflegepersonen (Kreis)"
label variable nl_01		"Niederlassungen insgesamt (Kreis)"
label variable nl_16		"Niederlassungen Gesundheits- und Sozialwesen (Kreis)"
label variable gew_an_01	"Gewerbeanmeldungen (Kreis)"
label variable gew_an_02	"Gewerbeanmeldungen: Neuerrichtungen (Kreis)"
label variable gew_an_03	"Gewerbeanmeldungen: Betriebsgründungen (Kreis)"
label variable gew_an_04	"Gewerbeanmeldungen: Zuzüge (Kreis)"
label variable gew_ab_01	"Gewerbeabmeldungen (Kreis)"
label variable gew_ab_02	"Gewerbeabmeldungen: Aufgaben (Kreis)"
label variable gew_ab_03	"Gewerbeabmeldungen: Betriebsaufgaben (Kreis)"
label variable gew_ab_04	"Gewerbeabmeldungen: Fortzüge (Kreis)"
label variable debt			"Schulden der Gemeinden und Gemeindeverbände, Tsd. EUR (Kreis)"
label variable einnahmen	"Bruttoeinnahmen der Gemeinden, EUR (Kreis)"
label variable ausgaben		"Bruttoausgaben der Gemeinden, EUR (Kreis)"
label variable ausg_pers	"Personalausgaben der Gemeinden, EUR (Kreis)"
label variable bip_pc		"BIP pro Kopf, EUR (Kreis)"


********************************************************************************************************************
*** e. Save

sort Steuerfnr Jahr
compress

*** Full balanced sample with external characteristics
save "$arbeitsdatenpfad/`outfile'.dta", replace

exit
