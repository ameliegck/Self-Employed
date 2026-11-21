********************************************************************************************************************
*** Child Penalties: Descriptive statistics by main income source before the first birth
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           04_descriptives.do
*** Created:           2026
*** Last updated:      07 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Descriptive statistics for mothers (F) and fathers (M) of the balanced sample, mostly by the main income
***   source in the pre-birth year (t-1): employed, independent professionals (self-employment), business,
***   capital income (no income only in the histograms, where it is dropped):
***     - number of first births by year and by "some self-employment / business income in the year before"
***     - cumulative share of persons with a first child by age, by main income source
***     - share with a 2nd / 3rd child and distance (years) between 1st and 2nd child, by main income source
***     - distribution of own income in t-1 (income bins), by main income source (entrepreneurial income pooled)
***   Nothing is saved; all changes of variables are only in memory.
***   Uses the user-written command ereplace (package egenmore).
***
*** STRUCTURE
***   0) Load data, correct the business / self-employment dummies (as in 03a), split main income
***      "entrepreneurial" (2) into self-employment (21) and business (22)
***   1) Birth count by some self-employment / business income in the year before (women, men)
***   2) Cumulative share with a first child by age 20-45, by main income in t-1 (women, men; line graphs shown
***      but not exported)
***   3) Share with a 2nd / 3rd child, by main income in t-1 (women, men)
***   4) Distance between 1st and 2nd child, by main income in t-1 (women, men)
***   5) Histograms of income in t-1 (21 / 22 pooled back to 2; capital and no income dropped; women, men with
***      female percentiles, men)
***   6) Share with income from more than one source (commented out, not run)
***
*** INPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced.dta (from 02c_regsample_variables.do)
***
*** OUTPUT DATA
***   none
***
*** OUTPUT FOR RELEASE
***   YES. Counts, shares, means and standard errors by group as Excel files in $outputpfad.
***   $outputpfad/birthcount2 (sheets: females, males)
***                          N first births by Jahr and some SE / business income in t-1
***   $outputpfad/cum_shares (sheets: females, males)
***                          share with first child by age (h), N by main income source
***   $outputpfad/morebirths (sheets: females, males, females_dist, males_dist)
***                          share with 2nd / 3rd child and SE; mean distance 1st to 2nd child and SE; N
***   $outputpfad/hist_income_by_source.xlsx (sheets: females, males_femalep, males)
***                          number of persons per income bin (2,000 EUR women, 2,500 EUR men) by main income source
***
*** VARIABLES USED (created in earlier do-files or raw data)
***   Variable               Description                                                                Source
***   Steuerfnr              Household ID (tax case)                                                    01_prepare_tpp_2018_Vollerhebung
***   Jahr                   Tax year                                                                   01_prepare_tpp_2018_Vollerhebung
***   by_child1-3            Birth year of the 1st / 2nd / 3rd child                                    02_sample_restrictions
***   FAlter, MAlter         Age woman / man at end of year                                             01_prepare_tpp_2018_Vollerhebung
***   FinData, MinData       Woman / man observed in data this year                                     02_sample_restrictions
***   Finc, Minc             Wage + entrepreneurial income woman / man, CPI-adjusted                    02_sample_restrictions
***   Finc_busi_adj          Business income woman, CPI-adjusted                                        01_prepare_tpp_2018_Vollerhebung
***   Finc_selfempl_adj      Self-employment income woman, CPI-adjusted                                 01_prepare_tpp_2018_Vollerhebung
***   Minc_busi_adj          Business income man, CPI-adjusted                                          01_prepare_tpp_2018_Vollerhebung
***   Minc_selfempl_adj      Self-employment income man, CPI-adjusted                                   01_prepare_tpp_2018_Vollerhebung
***   Fmainincome            Main income woman (1 wage, 2 entrepr., 3 capital, 4 none)                  02_sample_restrictions
***   Mmainincome            Main income man (1 wage, 2 entrepr., 3 capital, 4 none)                    02_sample_restrictions
***   d_Fmainentr            Woman: main income is entrepreneurial (yearly)                             02_sample_restrictions
***   d_Mmainentr            Man: main income is entrepreneurial (yearly)                               02_sample_restrictions
***   d_F/Mmainbusi          Woman / man: main income is business (yearly)                              02_sample_restrictions
***   d_F/Mmainselfemp       Woman / man: main income is self-employment (yearly)                       02_sample_restrictions
***   DPreSEInc(_M)          Woman (man): main income self-employment in pre-birth year                 02_sample_restrictions
***   DPreBusiInc(_M)        Woman (man): main income business in pre-birth year                        02_sample_restrictions
***   DSingle                Single filer (1 = yes, 0 = couple)                                         01_prepare_tpp_2018_Vollerhebung
***
*** VARIABLES CHANGED IN THIS FILE (in memory only)
***   Variable               Description
***   d_Fmainbusi            Woman: main income is business (1 if entr. and busi >= selfempl)
***   d_Fmainselfemp         Woman: main income is self-employment (1 if entr. and busi < selfempl)
***   d_Mmainbusi            Man: main income is business (as for the woman)
***   d_Mmainselfemp         Man: main income is self-employment (as for the woman)
***   DPreSEInc(_M)          Woman (man): main income self-employment in pre-birth year (corrected)
***   DPreBusiInc(_M)        Woman (man): main income business in pre-birth year (corrected)
***   Fmainincome            21 = self-employment, 22 = business (if DPreSEInc / DPreBusiInc); back to 2 in section 5
***   Mmainincome            As Fmainincome, with DPreSEInc_M / DPreBusiInc_M
***
*** VARIABLES GENERATED IN THIS FILE (in memory only)
***   Variable               Description
***   Fsome_inc, Msome_inc   Some business or self-employment income this year (not 0, not missing)
***   Fsome_inc_m1           Fsome_inc in the previous year (missing if previous year not observed)
***   Msome_inc_m1           Msome_inc in the previous year (missing if previous year not observed)
***   d_2kid, d_3kid         Has a 2nd / 3rd child
***   distance               Years between 1st and 2nd child
***   Within preserve / restore (not kept):
***   N                      Number of persons (birth count, morebirths)
***   afb                    Age at first birth (age in t-1 + 1)
***   h20-h45                Had first child by age 20 ... 45 (reshaped to h by age)
***   N20-N45                Number of persons by main income source (reshaped to N by age)
***   h_*                    h separately by main income source (separate)
***   sed_2kid, se_d_3kid    Standard error of the share with a 2nd / 3rd child
***   se_distance            Standard error of the distance
***   p1, p99                1st / 99th percentile of income in t-1
***   bin                    Income bin (2,000 EUR women, 2,500 EUR men)
***   _freq                  Number of persons per main income source and bin (contract)
***   temp_2                 Woman: income in t-1 below 10,000 EUR
***   sh_married             Mean of DSingle by main income source and temp_2 (see open points)
***   spouse_inc             Mean income of the husband by main income source and temp_2
********************************************************************************************************************



*** Load data
use "$arbeitsdatenpfad/reg_sample_balanced.dta", clear




*** correct the business / self-employment dummies before the split (same code as in
*** 03a_child_penalties_years.do; in reg_sample_balanced.dta from 02 they are all 0). Only in memory, not saved.

	* Main income business / self-employment per year (only if main income is entrepreneurial)
	replace d_Fmainbusi = 1 if d_Fmainentr == 1 &  Finc_busi_adj >= Finc_selfempl_adj
	replace d_Fmainbusi = . if FinData == .

	replace d_Fmainselfemp = 1 if d_Fmainentr == 1 &  Finc_busi_adj < Finc_selfempl_adj
	replace d_Fmainselfemp = . if FinData == .

	replace d_Mmainbusi = 1 if d_Mmainentr == 1 &  Minc_busi_adj >= Minc_selfempl_adj
	replace d_Mmainbusi = . if MinData == .

	replace d_Mmainselfemp = 1 if d_Mmainentr == 1 &  Minc_busi_adj < Minc_selfempl_adj
	replace d_Mmainselfemp = . if MinData == .

	* Main income self-employment / business in the pre-birth year, copied to all years of the household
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

	replace Fmainincome = 21 if Fmainincome == 2 & DPreSEInc == 1
	replace Fmainincome = 22 if Fmainincome == 2 & DPreBusiInc == 1

	replace Mmainincome = 21 if Mmainincome == 2 & DPreSEInc_M == 1
	replace Mmainincome = 22 if Mmainincome == 2 & DPreBusiInc_M == 1



*** birth count for some income that is self-employed in pre-birth year (but must not be main income)


gen Fsome_inc = (Finc_busi_adj != 0 & Finc_busi_adj != . | Finc_selfempl_adj != 0 & Finc_selfempl_adj != . )
gen Msome_inc = (Minc_busi_adj != 0 & Minc_busi_adj != . | Minc_selfempl_adj != 0 & Minc_selfempl_adj != . )

sort Steuerfnr Jahr

bys Steuerfnr: gen Fsome_inc_m1 = Fsome_inc[_n-1] if Jahr == (Jahr[_n-1] + 1)

bys Steuerfnr: gen Msome_inc_m1 = Msome_inc[_n-1] if Jahr == (Jahr[_n-1] + 1)


*	 FEMALES

preserve
	keep Steuerfnr Jahr by_child1 Fsome_inc_m1 FinData
	keep if Jahr == by_child1
	keep if FinData == 1

	collapse (count) N = Steuerfnr , by (Fsome_inc_m1 Jahr)

	export excel using "$outputpfad/birthcount2", firstrow(variables) sheet("females", replace)
restore

*	 MALES

preserve
	keep Steuerfnr Jahr by_child1 Msome_inc_m1 MinData
	keep if Jahr == by_child1
	keep if MinData == 1

	collapse (count) N = Steuerfnr , by (Msome_inc_m1 Jahr)

	export excel using "$outputpfad/birthcount2", firstrow(variables) sheet("males", replace)
restore


*** cumulative share of mothers/ fathers that had a child  by age ...
*** by Main income in prebirth year


*	 FEMALES

preserve
	keep if Jahr == by_child1 - 1 // keep pre-birth year
	keep if FinData

	gen afb = FAlter + 1 // age at first birth
	
	* Dummy: had child by age a 
	forvalues a = 20/45 {
		gen h`a' = afb <= `a'
	}
	
	
	* Sample count
	forvalues a = 20/45 {
		bys Fmainincome: egen N`a' = count(Steuerfnr)
	}

	* shares by main income source
	
	collapse h* N*, by(Fmainincome)
	reshape long h N, i(Fmainincome) j(age)

	* one line variable per income sources
	separate h, by(Fmainincome) gen(h_) veryshortlabel
	
	twoway line h age if Fmainincome == 1 || ///
	line h age if Fmainincome == 21 || ///
	line h age if Fmainincome == 22 || ///
	line h age if Fmainincome == 3 , ///
	legend(pos(6)  col(4) order (1 "Employed" 2 "Independent Professionals" 3 "Business" 4 "Capital") )
	
	*graph export "$outputpfad/cum_age_females.pdf", as(pdf) replace

	export excel using "$outputpfad/cum_shares", firstrow(variables) sheet("females", replace)
restore


*	 MALES

preserve
	keep if Jahr == by_child1 - 1 // keep pre-birth year
	keep if MinData

	gen afb = MAlter + 1 // age at first birth
	
	* Dummy: had child by age a 
	forvalues a = 20/45 {
		gen h`a' = afb <= `a'
	}
	
	* Sample count
	forvalues a = 20/45 {
		bys Mmainincome: egen N`a' = count(Steuerfnr)
	}
	
	* shares and counts by main income source
	
	collapse h*  N*, by(Mmainincome)
	reshape long h N, i(Mmainincome) j(age)

	* one line variable per income sources
	
	twoway line h age if Mmainincome == 1 || ///
	line h age if Mmainincome == 21 || ///
	line h age if Mmainincome == 22 || ///
	line h age if Mmainincome == 3 , ///
	legend(pos(6)  col(4) order (1 "Employed" 2 "Independent Professionals" 3 "Business" 4 "Capital") )
	
	*graph export "$outputpfad/cum_age_males.pdf", as(pdf) replace
	
	export excel using "$outputpfad/cum_shares", firstrow(variables) sheet("males", replace)
restore



*** share of mothers/ fathers that have a 2nd or higher order child
*** by income in pre-birth year

// Dummy: has second child/ has third child 

gen d_2kid = (by_child2 != .)
gen d_3kid = (by_child3 != .)


*	 FEMALES

preserve
	keep if Jahr == by_child1 - 1 // keep pre-birth year
	keep if FinData
	
	collapse (mean) d_2kid d_3kid (semean) sed_2kid = d_2kid se_d_3kid = d_3kid ///
	(count) N = Steuerfnr, by(Fmainincome)
	
	export excel using "$outputpfad/morebirths", firstrow(variables) sheet("females", replace)

restore

*	 MALES

preserve
	keep if Jahr == by_child1 - 1 // keep pre-birth year
	keep if MinData
	
	collapse (mean) d_2kid d_3kid (semean) sed_2kid = d_2kid se_d_3kid = d_3kid ///
	(count) N = Steuerfnr, by(Mmainincome)
	
	export excel using "$outputpfad/morebirths", firstrow(variables) sheet("males", replace)

restore


*** Time Distance to 2nd child,
*** by income in pre-birth year

gen distance = by_child2 - by_child1


*	 FEMALES

preserve
	keep if Jahr == by_child1 - 1 // keep pre-birth year
	keep if FinData
	
	collapse (mean) distance (semean) se_distance = distance ///
	(count) N = Steuerfnr, by(Fmainincome)
	
	export excel using "$outputpfad/morebirths", firstrow(variables) sheet("females_dist", replace)

restore

*	 MALES

preserve
	keep if Jahr == by_child1 - 1 // keep pre-birth year
	keep if MinData
	
	collapse (mean) distance (semean) se_distance = distance ///
	(count) N = Steuerfnr, by(Mmainincome)
	
	export excel using "$outputpfad/morebirths", firstrow(variables) sheet("males_dist", replace)

restore



*** Histograms of Income
*** by income in pre-birth year

* collapse liberal professionals and business owners

replace Fmainincome = 2 if Fmainincome == 21
replace Fmainincome = 2 if Fmainincome == 22

replace Mmainincome = 2 if Mmainincome == 21
replace Mmainincome = 2 if Mmainincome == 22


*	 FEMALES
	preserve
	
		keep if Jahr == by_child1 - 1 // keep pre-birth year
		keep if FinData

		* 1st and 95th percentile of income (do drop outliers)
		egen p1 = pctile(Finc), p(1)
		egen p99 = pctile(Finc), p(99)

		drop if Fmainincome == 3 // capital income
		drop if Fmainincome == 4 // no income

		*histogram Finc if inrange(Finc, p1, p99), width(0500) by(Fmainincome)
		*graph export "$outputpfad/hist_females.pdf", as(pdf) replace
		
		* 2000€ bins
		gen bin = floor(Finc/2000)*2000
		
		// export to Excel
		keep if inrange(Finc, p1, p99)
		contract Fmainincome bin // freq of people in bins
		export excel using "$outputpfad/hist_income_by_source.xlsx", firstrow(variables) sheet("females", replace)
		
		* are the ones earning so little different? Share married and if married mean husband income
		/*
		gen temp_2 = (Finc < 10000)
		
		bys Fmainincome temp_2: egen sh_married = mean(DSingle)
		bys Fmainincome temp_2: egen spouse_inc = mean(Minc)

		keep Fmainincome temp_2 sh_married spouse_inc
		duplicates drop // high likelihood of them being married. within SE souses on average earn bit less, but spouses in comparison to EMPL always earn more
		*/
		
	restore
	
	
*	 MALES
	preserve
	
		keep if Jahr == by_child1 - 1 // keep pre-birth year
		keep if MinData

		* 1st and 95th percentile of income (do drop outliers); use female income for both so same x-axis
		egen p1 = pctile(Finc), p(1)
		egen p99 = pctile(Finc), p(99)

		drop if Mmainincome == 3 // capital income
		drop if Mmainincome == 4 // no income

		*histogram Minc if inrange(Minc, p1, p99), width(2500) by(Mmainincome)
		*graph export "$outputpfad/hist_males_femalep.pdf", as(pdf) replace

		* 2500€ bins
		gen bin = floor(Minc/2500)*2500
		
		// export to Excel
		keep if inrange(Minc, p1, p99)
		contract Mmainincome bin // freq of people in bins
		export excel using "$outputpfad/hist_income_by_source.xlsx", firstrow(variables) sheet("males_femalep", replace)
		
	restore
	
	
*	 MALES
	preserve
	
		keep if Jahr == by_child1 - 1 // keep pre-birth year
		keep if MinData

		* 1st and 95th percentile of income (do drop outliers)
		egen p1 = pctile(Minc), p(1)
		egen p99 = pctile(Minc), p(99)

		drop if Mmainincome == 3 // capital income
		drop if Mmainincome == 4 // no income

		*histogram Minc if inrange(Minc, p1, p99), width(2500) by(Mmainincome)
		*graph export "$outputpfad/hist_males.pdf", as(pdf) replace

		* 2500€ bins
		gen bin = floor(Minc/2500)*2500
		
		// export to Excel
		keep if inrange(Minc, p1, p99)
		contract Mmainincome bin // freq of people in bins
		export excel using "$outputpfad/hist_income_by_source.xlsx", firstrow(variables) sheet("males", replace)
		
	restore
	


*** share of individuals having income from more than one source


/*
*	 FEMALES
	preserve
	keep if Jahr == by_child1 - 1 // keep pre-birth year
	keep if FinData

	local inc Finc_labor_adj Finc_selfempl_adj Finc_agri_adj Finc_busi_adj 

	* zeros are set to missing
	foreach v of local inc {
		gen t_`v' = `v' if `v' != 0
	}

	egen n_inc = rownonmiss(t_*) // number of sources (non-zero, non-missing)
	egen inc_main = rowmax(t_*) // main income = highest value
	egen inc_tot = rowtotal(`inc'), missing // total income
	drop t_*

	gen multi_inc = n_inc > 1 // more than one source of income

	gen inc_side = (inc_tot - inc_main)

	gen share = inc_side / inc_tot
restore


*	 MALES
preserve
	keep if Jahr == by_child1 - 1 // keep pre-birth year
	keep if MinData

	local inc Minc_labor_adj Minc_selfempl_adj Minc_agri_adj Minc_busi_adj 

	* zeros are set to missing
	foreach v of local inc {
		gen t_`v' = `v' if `v' != 0
	}

	egen n_inc = rownonmiss(t_*) // number of sources (non-zero, non-missing)
	egen inc_main = rowmax(t_*) // main income = highest value
	egen inc_tot = rowtotal(`inc'), missing // total income
	drop t_*

	gen multi_inc = n_inc > 1 // more than one source of income

	gen inc_side = (inc_tot - inc_main)

	gen share = inc_side / inc_tot

restore
*/


	
	
