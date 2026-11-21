********************************************************************************************************************
*** Child Penalties: Descriptive statistics - birth counts and mean incomes by event time
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           04b_descriptives_birthcount_income.do
*** Created:           07 July 2026
*** Last updated:      11 November 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Descriptive statistics in addition to 04_descriptives.do:
***   - number of first births per year, all and by main income source in the pre-birth year (women, men);
***     the entrepreneurial income is split into self-employment (21) and business (22)
***   - mean income by type and event time (all; by main income in the year; by main income in t-1)
***   Nothing is saved; all changes of variables are only in memory. birthcount.xlsx is read by
***   R_plots/plots_fertility_types.R (plot 4).
***
*** INPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced.dta (from 02c_regsample_variables.do)
***
*** OUTPUT DATA
***   none
***
*** OUTPUT FOR RELEASE
***   YES. Counts and means in Excel; counts below 10 are set to missing in the birth counts and in the pooled
***   income means.
***   $outputpfad/birthcount.xlsx (sheets: all, income_type_female, income_type_male)
***   $outputpfad/income.xlsx     (sheets: females_all, males_all, females_maininc, males_maininc,
***                                females_mainincprebirth, males_mainincprebirth)
***
*** VARIABLES USED (created in earlier do-files)
***   Steuerfnr, Jahr, DHeirat, ef19, Finc_*_adj, Minc_*_adj                     01_prepare_tpp_2018_Vollerhebung
***   by_child1, event_time, Finc, Minc, FinData, MinData, Fmainincome, Mmainincome,
***   d_Fmainentr, d_Mmainentr, d_F/Mmainbusi, d_F/Mmainselfemp, DPreSEInc(_M), DPreBusiInc(_M)   02 / 02c
***
*** VARIABLES GENERATED IN THIS FILE (in memory only)
***   Fmainincome_prebirth   Main income woman in the pre-birth year (21 self-employment, 22 business)
***   Mmainincome_prebirth   Main income man in the pre-birth year (21 self-employment, 22 business)
********************************************************************************************************************

********************************************************************************
***	Summary statistics **
********************************************************************************

use "$arbeitsdatenpfad/reg_sample_balanced.dta", clear

/* I am looking at individuals that have first kids in 2002-2018 and their households, e.g. married spouses if available */
/* Due to balancing on t-2 to t+5 I effectively observe only births from 2004-2015*/

tab by_child1

// 1 = Lohneinkommen, 21 = Selbstständiges Einkommen (Freiberuflich), 22 = Selbstständiges Einkommen (Gewerbe),  3 = Kapitaleinkommen, 4 = kein Einkommen
// main income in prebirth year


	gen Fmainincome_prebirth = 0

	replace Fmainincome_prebirth = Fmainincome
	replace Fmainincome_prebirth = 0 if Jahr < (by_child1 - 1)
	replace Fmainincome_prebirth = 0 if Jahr > (by_child1 - 1)
	bys Steuerfnr: ereplace Fmainincome_prebirth = max(Fmainincome_prebirth)

	gen Mmainincome_prebirth = 0

	replace Mmainincome_prebirth = Mmainincome
	replace Mmainincome_prebirth = 0 if Jahr < (by_child1 - 1)
	replace Mmainincome_prebirth = 0 if Jahr > (by_child1 - 1)
	bys Steuerfnr: ereplace Mmainincome_prebirth = max(Mmainincome_prebirth)


	* correct for more cases (due to data changes) from 2013 onwards
	replace Fmainincome_prebirth = 0 if DHeirat == 1 & by_child1 == Jahr
	bys Steuerfnr Jahr: replace Fmainincome_prebirth = 0 if (by_child1 - 1) == Jahr & Finc == 0 & Minc != 0 & ef19 == 1
	by Steuerfnr: ereplace Fmainincome_prebirth = min(Fmainincome_prebirth)
	
	bys Steuerfnr Jahr: replace Mmainincome_prebirth = 0 if (by_child1 - 1) == Jahr & Finc != 0 & Minc == 0 & ef19 == 1
	by Steuerfnr: ereplace Mmainincome_prebirth = min(Mmainincome_prebirth)

	
	
// correct the business / self-employment dummies (all 0 in 02)
	
	replace d_Fmainbusi = 1 if d_Fmainentr == 1 &  Finc_busi_adj >= Finc_selfempl_adj
	replace d_Fmainbusi = . if FinData == .

	replace d_Fmainselfemp = 1 if d_Fmainentr == 1 &  Finc_busi_adj < Finc_selfempl_adj
	replace d_Fmainselfemp = . if FinData == .

	replace d_Mmainbusi = 1 if d_Mmainentr == 1 &  Minc_busi_adj >= Minc_selfempl_adj
	replace d_Mmainbusi = . if MinData == .

	replace d_Mmainselfemp = 1 if d_Mmainentr == 1 &  Minc_busi_adj < Minc_selfempl_adj
	replace d_Mmainselfemp = . if MinData == .

	replace DPreSEInc = 1 if Fmainincome == 2 & d_Fmainselfemp == 1
	replace DPreSEInc = 0 if Jahr < (by_child1 - 1)
	replace DPreSEInc = 0 if Jahr > (by_child1 - 1)
	bys Steuerfnr: ereplace DPreSEInc = max(DPreSEInc)

	replace DPreBusiInc = 1 if Fmainincome == 2 & d_Fmainbusi == 1
	replace DPreBusiInc = 0 if Jahr < (by_child1 - 1)
	replace DPreBusiInc = 0 if Jahr > (by_child1 - 1)
	bys Steuerfnr: ereplace DPreBusiInc = max(DPreBusiInc)

	replace DPreSEInc_M = 1 if Mmainincome == 2 & d_Mmainselfemp == 1
	replace DPreSEInc_M = 0 if Jahr < (by_child1 - 1)
	replace DPreSEInc_M = 0 if Jahr > (by_child1 - 1)
	bys Steuerfnr: ereplace DPreSEInc_M = max(DPreSEInc_M)

	replace DPreBusiInc_M = 1 if Mmainincome == 2 & d_Mmainbusi == 1
	replace DPreBusiInc_M = 0 if Jahr < (by_child1 - 1)
	replace DPreBusiInc_M = 0 if Jahr > (by_child1 - 1)
	bys Steuerfnr: ereplace DPreBusiInc_M = max(DPreBusiInc_M)

// split entrepreneurial income type into SE and Business 

	replace Fmainincome_prebirth = 21 if Fmainincome_prebirth == 2 & DPreSEInc == 1
	replace Fmainincome_prebirth = 22 if Fmainincome_prebirth == 2 & DPreBusiInc == 1

	replace Mmainincome_prebirth = 21 if Mmainincome_prebirth == 2 & DPreSEInc_M == 1
	replace Mmainincome_prebirth = 22 if Mmainincome_prebirth == 2 & DPreBusiInc_M == 1

	

// birth count each year, all individuals
********************************************************************************
preserve

	keep if Jahr == by_child1

	collapse(count) birth_count = Steuerfnr, by(Jahr)
	replace birth_count = . if birth_count < 10 // output restriction
	export excel using "$outputpfad/birthcount", firstrow(variables) sheet("all", replace)

restore


// birth count each year, split by income type (female)
// (measured pre-birth year)
********************************************************************************
preserve

	keep if FinData == 1
	drop if Fmainincome_prebirth == 0
	keep if Jahr == by_child1
	
	collapse(count) birth_count = Steuerfnr, by(Fmainincome_prebirth Jahr)
	replace birth_count = . if birth_count < 10 // output restriction
	export excel using "$outputpfad/birthcount", firstrow(variables) sheet("income_type_female", replace)

/* Interpretation: Number of births in a year in which the mother had as main source of income 1) wage income,
21) Freiberuflich, 22) Gewerbe, 3) capital income, 4) no income in the year before birth. */	
	
	
restore



// birth count each year, split by income type (male)
// (measured pre-birth year)
********************************************************************************
preserve

	keep if MinData == 1
	drop if Mmainincome_prebirth == 0
	keep if Jahr == by_child1	
	
	collapse(count) birth_count = Steuerfnr, by(Mmainincome_prebirth Jahr)
	replace birth_count = . if birth_count < 10 // output restriction
	export excel using "$outputpfad/birthcount", firstrow(variables) sheet("income_type_male", replace)

/* Interpretation: Number of births in a year in which the father had as main source of income 1) wage income,
21) Freiberuflich, 22) Gewerbe, 3) capital income, 4) no income in the year before birth. */	
	
restore

// average income each income type and all income (pooled)
// over event years
********************************************************************************
preserve

	keep if FinData == 1

	collapse (mean) Finc_labor_adj Finc_labornet_adj Finc_selfempl_adj Finc_busi_adj Finc_agri_adj Finc_entr_adj Finc (semean) Finc_labor_adj_se = Finc_labor_adj Finc_labornet_adj_se = Finc_labornet_adj Finc_selfempl_adj_se = Finc_selfempl_adj Finc_busi_adj_se = Finc_busi_adj Finc_agri_adj_se = Finc_agri_adj Finc_entr_adj_se = Finc_entr_adj Finc_se = Finc (count) N = Steuerfnr, by(event_time)
	replace N = . if N < 10 // output restriction
	export excel using "$outputpfad/income", firstrow(variables) sheet("females_all", replace)

restore

preserve

	keep if MinData == 1

	collapse (mean) Minc_labor_adj Minc_labornet_adj Minc_selfempl_adj Minc_busi_adj Minc_agri_adj Minc_entr_adj Minc (semean) Minc_labor_adj_se = Minc_labor_adj Minc_labornet_adj_se = Minc_labornet_adj Minc_selfempl_adj_se = Minc_selfempl_adj Minc_busi_adj_se = Minc_busi_adj Minc_agri_adj_se = Minc_agri_adj Minc_entr_adj_se = Minc_entr_adj Minc_se= Minc (count) N = Steuerfnr, by(event_time)
	replace N = . if N < 10 // output restriction
	export excel using "$outputpfad/income", firstrow(variables) sheet("males_all", replace)

restore



// average income each income type and all income (by main income in a year)
// over event years
********************************************************************************
preserve

	keep if FinData == 1
	drop if Fmainincome == 0

	collapse (mean) Finc_labor_adj Finc_labornet_adj Finc_selfempl_adj Finc_busi_adj Finc_agri_adj Finc_entr_adj Finc (semean) Finc_labor_adj_se = Finc_labor_adj Finc_labornet_adj_se = Finc_labornet_adj Finc_selfempl_adj_se = Finc_selfempl_adj Finc_busi_adj_se = Finc_busi_adj Finc_agri_adj_se = Finc_agri_adj Finc_entr_adj_se = Finc_entr_adj Finc_se = Finc (count) N = Steuerfnr, by(event_time Fmainincome)
	export excel using "$outputpfad/income", firstrow(variables) sheet("females_maininc", replace)

restore

preserve

	keep if MinData == 1
	drop if Mmainincome == 0

	collapse (mean) Minc_labor_adj Minc_labornet_adj Minc_selfempl_adj Minc_busi_adj Minc_agri_adj Minc_entr_adj Minc (semean) Minc_labor_adj_se = Minc_labor_adj Minc_labornet_adj_se = Minc_labornet_adj Minc_selfempl_adj_se = Minc_selfempl_adj Minc_busi_adj_se = Minc_busi_adj Minc_agri_adj_se = Minc_agri_adj Minc_entr_adj_se = Minc_entr_adj Minc_se= Minc (count) N = Steuerfnr, by(event_time Mmainincome)
	export excel using "$outputpfad/income", firstrow(variables) sheet("males_maininc", replace)

restore



// average income each income type and all income (by main income in a year)
// over event years
********************************************************************************
preserve

	keep if FinData == 1
	drop if Fmainincome_prebirth == 0

	collapse (mean) Finc_labor_adj Finc_labornet_adj Finc_selfempl_adj Finc_busi_adj Finc_agri_adj Finc_entr_adj Finc (semean) Finc_labor_adj_se = Finc_labor_adj Finc_labornet_adj_se = Finc_labornet_adj Finc_selfempl_adj_se = Finc_selfempl_adj Finc_busi_adj_se = Finc_busi_adj Finc_agri_adj_se = Finc_agri_adj Finc_entr_adj_se = Finc_entr_adj Finc_se = Finc (count) N = Steuerfnr, by(event_time Fmainincome_prebirth)
	export excel using "$outputpfad/income", firstrow(variables) sheet("females_mainincprebirth", replace)

restore

preserve

	keep if MinData == 1
	drop if Mmainincome_prebirth == 0

	collapse (mean) Minc_labor_adj Minc_labornet_adj Minc_selfempl_adj Minc_busi_adj Minc_agri_adj Minc_entr_adj Minc (semean) Minc_labor_adj_se = Minc_labor_adj Minc_labornet_adj_se = Minc_labornet_adj Minc_selfempl_adj_se = Minc_selfempl_adj Minc_busi_adj_se = Minc_busi_adj Minc_agri_adj_se = Minc_agri_adj Minc_entr_adj_se = Minc_entr_adj Minc_se= Minc (count) N = Steuerfnr, by(event_time Mmainincome_prebirth)
	export excel using "$outputpfad/income", firstrow(variables) sheet("males_mainincprebirth", replace)

restore





