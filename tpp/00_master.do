********************************************************************************************************************
*** Child Penalties (TPP): Master file
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018 + external regional data (see regional_data/)
*** Do-file:           00_master.do
*** Created:           07 July 2026
*** Last updated:      12 December 2026
*** Author:            Amelie Grosenick
*** Log file:          $outputpfad/log/child_penalties.log (opened here)
***
*** PURPOSE
***   Runs the whole TPP pipeline: from the original extract to all results. Paths come from config.do (copy
***   config_template.do to config.do and fill it in). Choose the parts with the switches.
***
*** STRUCTURE
***   A) Data preparation (no results, no release necessary)
***      01  01_prepare_tpp_2018_Vollerhebung    original extract -> long panel, all base variables
***      02  02_sample_restrictions              mothers with first birth 2002-2018, balanced panels p5 and p4
***      02b 02b_merge_ext_merkmale (p5, p4)      merge external regional characteristics
***      02c 02c_regsample_variables             reg_sample_balanced.dta for all event studies
***      02d 02d_sample_predicted_work           predicted work after birth (adds DLikelyWork / DLikelyNoWork)
***   B) Child penalty event studies (results, release necessary)
***      03  03_child_penalties                  event studies by main income in t-1 (all, married, single)
***      03a 03a_child_penalties_years           by birth cohort of the first child
***      03b 03b_child_penalties_twoyearsbefore  same main income source in t-2 and t-1
***      03c 03c_child_penalties_incsplit        by income before birth
***      03d 03d_child_penalties_ext_margin      extensive margin and stayers
***      03e 03e_child_penalties_se_entry        who becomes self-employed after birth
***      04  04_descriptives                     birth counts, cumulative shares, more births, income bins
***      04b 04b_descriptives_birthcount_income  birth counts and mean incomes by event time
***      05  05_spouses                          child penalties of the spouses
***      06a 06a_compute_weights                 cell weights (no results)
***      06b 06b_child_penalties_reweighted      reweighted event studies
***   C) Childcare expansion (results, release necessary)
***      07  07_cc_create_regression_sample      Kreis treatment, regression sample (p5 and p4)
***      07b 07b_cc_regressions_rollout          DiD event studies (p5 -> balanced_5, p4 -> balanced_4)
***      08  08_cc_kleven                        Kleven et al. (2024) specification (p5)
***      08b 08b_cc_kleven_plots                 plots of the results of 08 (no release necessary)
***   Delete intermediate data sets (switch CLEANUP)
***
*** ORDER
***   The order matters: 02c needs 02, 02b/07 need the external data (regional_data/), 03-06 need 02c, 07b needs
***   07 of the same panel, 08 needs 07 p5. 02d and 03b add variables to reg_sample_balanced.dta (overwrite).
***
*** USER-WRITTEN COMMANDS
***   ereplace, egenmore (ssc install ereplace / egenmore), coefplot (ssc install coefplot)
********************************************************************************************************************

*******************************************************************************************************************
*** General settings

clear all
version 18.5		// has to be adjusted
set more off
set logtype text
set linesize 255

set maxvar 10000
set maxiter 20
set matsize 10000	// prevents the code from stopping because of the small default size (400)


*******************************************************************************************************************
*** Paths: all paths are set in config.do (not part of the repository, see config_template.do)

*** Run 00_master.do with the tpp folder as working directory (cd "<path>/tpp"), so that config.do is found.
capture confirm file "config.do"
if _rc {
	di as error "config.do not found. Copy config_template.do to config.do and fill in the paths."
	exit 601
}
do "config.do"

*** Optional ado path for user-written commands
if "$adopath" != "" sysdir set PERSONAL "$adopath"
mata mata mlib index

cap mkdir "$outputpfad"
cap mkdir "$outputpfad/log"


*******************************************************************************************************************
*** Program settings: choose which parts to run (1 = run, 0 = do not run)

*** A) Data preparation
global PREP 	 	 = 1		// 01_prepare_tpp_2018_Vollerhebung
global SAMPLE 	 	 = 1		// 02_sample_restrictions
global EXT	 	 	 = 1		// 02b_merge_ext_merkmale (p5 and p4)
global REGSAMPLE	 = 1		// 02c_regsample_variables
global PREDWORK		 = 1		// 02d_sample_predicted_work

*** B) Child penalty event studies
global REG			 = 1		// 03_child_penalties
global REG_YEARS	 = 1		// 03a_child_penalties_years
global REG_TWOYEARS	 = 1		// 03b_child_penalties_twoyearsbefore
global REG_INCSPLIT	 = 1		// 03c_child_penalties_incsplit
global REG_EXTMARGIN = 1		// 03d_child_penalties_ext_margin
global REG_SEENTRY	 = 1		// 03e_child_penalties_se_entry
global DESC			 = 1		// 04_descriptives and 04b_descriptives_birthcount_income
global SPOUSE		 = 1		// 05_spouses
global WEIGHT		 = 1		// 06a_compute_weights and 06b_child_penalties_reweighted

*** C) Childcare expansion
global CC_ROLLOUT	 = 1		// 07_cc_create_regression_sample + 07b_cc_regressions_rollout (p5 and p4)
global CC_KLEVEN	 = 1		// 08_cc_kleven + 08b_cc_kleven_plots (needs 07 p5)

*** Delete intermediate data sets at the end (1 = yes)
global CLEANUP		 = 0

*** Macros for the log file
global outputname child_penalties


*******************************************************************************************************************
*** Start the log file

capture log close
log using "$outputpfad/log/$outputname.log", replace


********************************************************************************************************************
*** A) Data preparation (no results, no release necessary)

if $PREP == 1 {
	di "01 Data preparation"
	do "$dofilepfad/01_prepare_tpp_2018_Vollerhebung"
}

if $SAMPLE == 1 {
	di "02 Sample restrictions"
	do "$dofilepfad/02_sample_restrictions"
}

if $EXT == 1 {
	di "02b Merge external characteristics, panel balanced 5 years"
	do "$dofilepfad/02b_merge_ext_merkmale" p5

	di "02b Merge external characteristics, panel balanced 4 years"
	do "$dofilepfad/02b_merge_ext_merkmale" p4
}

if $REGSAMPLE == 1 {
	di "02c Regression sample of the event studies"
	do "$dofilepfad/02c_regsample_variables"
}

if $PREDWORK == 1 {
	di "02d Predicted work after birth"
	do "$dofilepfad/02d_sample_predicted_work"
}


********************************************************************************************************************
*** B) Child penalty event studies (results, release necessary)

if $REG == 1 {
	di "03 Child penalties"
	do "$dofilepfad/03_child_penalties"
}

if $REG_YEARS == 1 {
	di "03a Child penalties by birth cohort"
	do "$dofilepfad/03a_child_penalties_years"
}

if $REG_TWOYEARS == 1 {
	di "03b Child penalties, same main income in t-2 and t-1"
	do "$dofilepfad/03b_child_penalties_twoyearsbefore"
}

if $REG_INCSPLIT == 1 {
	di "03c Child penalties by income before birth"
	do "$dofilepfad/03c_child_penalties_incsplit"
}

if $REG_EXTMARGIN == 1 {
	di "03d Child penalties, extensive margin and stayers"
	do "$dofilepfad/03d_child_penalties_ext_margin"
}

if $REG_SEENTRY == 1 {
	di "03e Self-employment entry after birth"
	do "$dofilepfad/03e_child_penalties_se_entry"
}

if $DESC == 1 {
	di "04 Descriptives"
	do "$dofilepfad/04_descriptives"
	do "$dofilepfad/04b_descriptives_birthcount_income"
}

if $SPOUSE == 1 {
	di "05 Spouses"
	do "$dofilepfad/05_spouses"
}

if $WEIGHT == 1 {
	di "06 Reweighting and reweighted event studies"
	do "$dofilepfad/06a_compute_weights"
	do "$dofilepfad/06b_child_penalties_reweighted"
}


********************************************************************************************************************
*** C) Childcare expansion (results, release necessary)

if $CC_ROLLOUT == 1 {
	di "07 Childcare rollout, panel balanced 5 years"
	do "$dofilepfad/07_cc_create_regression_sample" p5
	do "$dofilepfad/07b_cc_regressions_rollout"

	di "07 Childcare rollout, panel balanced 4 years"
	do "$dofilepfad/07_cc_create_regression_sample" p4
	do "$dofilepfad/07b_cc_regressions_rollout"
}

if $CC_KLEVEN == 1 {
	di "08 Childcare expansion, Kleven et al. (2024) specification"
	do "$dofilepfad/08_cc_kleven"
	do "$dofilepfad/08b_cc_kleven_plots"
}


********************************************************************************************************************
*** Delete intermediate data sets

if $CLEANUP == 1 {
	cap erase "$arbeitsdatenpfad/tpp_2001_2018_clean_Vollerhebung_ags.dta"
	cap erase "$arbeitsdatenpfad/reg_sample_balanced_ags.dta"
	cap erase "$arbeitsdatenpfad/reg_sample_balanced_p4_ags.dta"
	cap erase "$arbeitsdatenpfad/reg_sample_balanced_ags_ext.dta"
	cap erase "$arbeitsdatenpfad/reg_sample_balanced_ags_ext_p4.dta"
	cap erase "$arbeitsdatenpfad/cc_regsample.dta"
	cap erase "$arbeitsdatenpfad/cc_regsample_p4.dta"
	cap erase "$arbeitsdatenpfad/predicted_work.dta"
	cap erase "$arbeitsdatenpfad/se_entry_pred.dta"
	* reg_sample_balanced.dta is kept (input of all event studies)
}


*** Close the log file
log close

exit
