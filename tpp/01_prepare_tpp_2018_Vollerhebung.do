********************************************************************************************************************
*** Child Penalties: Data preparation
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           01_prepare_tpp_2018_Vollerhebung.do
*** Created:           07 July 2026
*** Last updated:      10 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Loads the raw Taxpayer Panel (wide format), reshapes it to long format, keeps couples/mothers with a
***   first child after 2001 and creates separate variables for men (prefix M) and women (prefix F), tax
***   classes, CPI-adjusted incomes and control variables. This is the ONLY do-file that loads the original
***   data; all other files load from $arbeitsdatenpfad.
***   The extract (Sonderauswertung 2026) contains the municipality code (AGS, ef7) instead of the federal
***   state (bl), plus trade code and commuting distance.
***
*** STRUCTURE
***   a) Macros with the variables to load
***   b) Load data set
***   c) Reshape wide to long
***   d) Adjust formats (destring, missing birth years)
***   e) Sample: mothers with first child after 2001
***   f) Dummy single, newly married, woman filing alone
***   g) Labels of the input variables
***   h) Separate variables for men and women (A/B codes, change of coding in 2012)
***   i) Tax classes of men and women
***   j) Outcome and control variables (CPI-adjusted incomes), municipality / district / federal state from AGS
***   k) Labels of the new variables, save
***
*** INPUT DATA
***   $vollmaterial/$dateiname (set in config.do): ORIGINAL DATA
***
*** OUTPUT DATA
***   $arbeitsdatenpfad/tpp_2001_2018_clean_Vollerhebung_ags.dta   (erased at the end of 00_master.do if CLEANUP = 1)
***
*** OUTPUT FOR RELEASE
***   NO. Data preparation only. The log contains counts and frequency tables (count, tab Jahr, tab ef8), not
***   for release.
***
*** NOTES
***   - Macro einkuenfte_ind_wide is built from $einkuenfte_hh_wide (typo). The macro is not used afterwards
***     (variables_wide is built separately), so there is no effect.
***   - bl / DWest are derived from the AGS, which is only observed from 2012 on, and are filled backwards with
***     the first observed AGS. Persons who moved between Laender before 2012 are therefore assigned the wrong
***     Land in early years. Years AFTER the first observed AGS with a missing AGS are not filled (stay missing).
***   - kreis is the district at the territorial status of the respective year. For merging
***     the regional data, harmonise with regional_crosswalk_2000_2020.dta (key: gemeindeschluessel, jahr).
***   - ef7 is handled as string or numeric. If ef22 / ef23 contain non-numeric characters, destring leaves them
***     as string and section h stops; then use "destring ..., replace force" or keep them as string.
***
*** VARIABLES USED (created in earlier do-files or raw data)
***   Variable               Description                                                                Source
***   vj*ef7                 Official municipality code (AGS), only from 2012                           TPP raw data
***   vj*c36116             Year of birth 1st child                                                    TPP raw data
***   vj*c36216              Year of birth 2nd child                                                    TPP raw data
***   vj*c36316              Year of birth 3rd child                                                    TPP raw data
***   vj*c65101              Income agriculture/forestry A                                              TPP raw data
***   vj*c65102              Income agriculture/forestry B                                              TPP raw data
***   vj*c65121              Business income A                                                          TPP raw data
***   vj*c65122              Business income B                                                          TPP raw data
***   vj*c65141              Self-employment income A                                                   TPP raw data
***   vj*c65142              Self-employment income B                                                   TPP raw data
***   vj*c65163              Gross wage A                                                               TPP raw data
***   vj*c65164              Gross wage B                                                               TPP raw data
***   vj*c65221              Capital income A                                                           TPP raw data
***   vj*c65222              Capital income B                                                           TPP raw data
***   vj*c65241              Rental income A                                                            TPP raw data
***   vj*c65242              Rental income B                                                            TPP raw data
***   vj*c65261              Other income A                                                             TPP raw data
***   vj*c65262              Other income B                                                             TPP raw data
***   vj*c66210              Creditable wage tax A                                                      TPP raw data
***   vj*c66211              Creditable wage tax B                                                      TPP raw data
***   vj*c87041              Relevant km for commuting allowance, 1st entry A                           TPP raw data
***   vj*c88041              Relevant km for commuting allowance, 1st entry B                           TPP raw data
***   vj*c87111              Commuting allowance: one-way distance km, 1st entry A                      TPP raw data
***   vj*c88111              Commuting allowance: one-way distance km, 1st entry B                      TPP raw data
***   vj*ef1                 Income tax flag (Merker ESt)                                               TPP raw data
***   vj*ef10                Tax class combination (until 2011)                                         TPP raw data
***   vj*ef10u1              Tax class person A (from 2012)                                             TPP raw data
***   vj*ef10u2              Tax class person B (from 2012)                                             TPP raw data
***   vj*ef18                Type of assessment (Veranlagungsart)                                       TPP raw data
***   vj*ef19                Basic/splitting tariff (1 = basic, 2 = splitting)                          TPP raw data
***   vj*ef22                Trade code (Gewerbekennzahl) person A                                      TPP raw data
***   vj*ef23                Trade code (Gewerbekennzahl) person B                                      TPP raw data
***   vj*ef43                Year of birth person A                                                     TPP raw data
***   vj*ef44                Year of birth person B                                                     TPP raw data
***   vj*ef8                 Sex of filer (1 = female)                                                  TPP raw data
***   vj*ida                 Panel ID person A                                                          TPP raw data
***   vj*idb                 Panel ID person B                                                          TPP raw data
***
*** VARIABLES GENERATED IN THIS FILE
***   Variable               Description
***   Jahr                   Tax year
***   Steuerfnr              Tax case ID (row number of wide data)
***   DSingle                Single filer (1 = yes, 0 = couple)
***   DFrau_Single           Single filer is a woman (1 = yes)
***   DHeirat                Newly married couple in this year
***   Dnewlywed              Couple newly married at least once
***   Hochzeitsjahr          Year of marriage
***   Mef43                  Year of birth man
***   Fef43                  Year of birth woman
***   Mef22                  Trade code man (missing if 0)
***   Fef22                  Trade code woman (missing if 0)
***   Mc87041                Relevant km for commuting allowance man
***   Fc87041                Relevant km for commuting allowance woman
***   Mc87111                Commuting allowance: one-way distance km man
***   Fc87111                Commuting allowance: one-way distance km woman
***   Mc65101                Income agriculture/forestry man
***   Fc65101                Income agriculture/forestry woman
***   Mc65121                Business income man
***   Fc65121                Business income woman
***   Mc65141                Self-employment income man
***   Fc65141                Self-employment income woman
***   Mc65163                Gross wage man
***   Fc65163                Gross wage woman
***   Mc65221                Capital income man
***   Fc65221                Capital income woman
***   Mc65241                Rental income man
***   Fc65241                Rental income woman
***   Mc65261                Other income man
***   Fc65261                Other income woman
***   Mc66211                Creditable wage tax man (EUR)
***   Fc66211                Creditable wage tax woman (EUR)
***   MSteuerklasse          Tax class man
***   FSteuerklasse          Tax class woman
***   Steuerklassenkombination Tax class combination of the couple
***   D11                    Tax class combination 1/1 in marriage year
***   D11_ever               Tax class combination 1/1 at least once
***   D44                    Tax class combination 4/4
***   D35                    Tax class combination 3/5
***   D53                    Tax class combination 5/3
***   DM3                    Tax class combination 3/.
***   DF3                    Tax class combination ./3
***   DM4                    Tax class combination 4/.
***   DF4                    Tax class combination ./4
***   DM5                    Tax class combination 5/.
***   DF5                    Tax class combination ./5
***   Dmissingtaxclass       No tax class reported
***   vpi                    Consumer price index (base 2020 = 1)
***   Finc_labor_adj         Gross wage woman, CPI-adjusted
***   Minc_labor_adj         Gross wage man, CPI-adjusted
***   Finc_labornet          Net wage woman
***   Minc_labornet          Net wage man
***   Finc_labornet_adj      Net wage woman, CPI-adjusted
***   Minc_labornet_adj      Net wage man, CPI-adjusted
***   Finc_selfempl_adj      Self-employment income woman, CPI-adjusted
***   Minc_selfempl_adj      Self-employment income man, CPI-adjusted
***   Finc_busi_adj          Business income woman, CPI-adjusted
***   Minc_busi_adj          Business income man, CPI-adjusted
***   Finc_agri_adj          Agriculture income woman, CPI-adjusted
***   Minc_agri_adj          Agriculture income man, CPI-adjusted
***   Finc_entr_adj          Entrepreneurial income woman (self-empl. + business + agri), CPI-adjusted
***   Minc_entr_adj          Entrepreneurial income man (self-empl. + business + agri), CPI-adjusted
***   Finc_cap_adj           Capital + rental + other income woman, CPI-adjusted
***   Minc_cap_adj           Capital + rental + other income man, CPI-adjusted
***   DJahr*                 Year dummies
***   MAlter                 Age man at end of year
***   FAlter                 Age woman at end of year
***   Dotherinc              Any capital/rental/other income in household
***   gemeindeschluessel     AGS as observed in the data (8-digit string, from 2012 only)
***   gemeindeschluessel_filled AGS; years before the first observed AGS filled with the first observed AGS
***   Dgemeinde_imputed      AGS filled backwards in this year (1 = yes)
***   kreis                  District code (first 5 digits of gemeindeschluessel_filled, string)
***   bl                     Federal state (first 2 digits of gemeindeschluessel_filled, numeric)
***   DWest                  West Germany
********************************************************************************************************************

********************************************************************************************************************
*** a. Macros for the data preparation
/*
*** Notes:
	The data set is a wide panel. The following macros contain all variables that are loaded.
	By changing the variables in these macros, you choose which variables are in the data set.
	Two types of macros are created:

	- Macros wide panel: contain the variable names of the original data set

	- Macros long panel: contain the variable names of the data set in long form

	The variable names of both macro types are "nested". For example, the original sex
	variables are called vj01ef8 (year 2001), vj02ef8 (year 2002) etc. In the long panel the
	equivalent variable is called "ef8".

	How the macros are created:
	- Create macros for the long panel
	- Create the wide panel macros automatically by putting the prefix vj* in front of all
	  variables of the long panel macros

*/

*** Macro long: characteristics
global charakteristika_long		ef7			/// official municipality code (AGS), only from 2012
								ef1			/// income tax flag
								ef8			/// sex of filer
								ef10		/// tax class until 2011
								ef10u1		/// tax class A from 2012
								ef10u2		/// tax class B from 2012
								ef18		/// type of assessment
								ef19		//  basic/splitting tariff

*** Macro long: individual characteristics, separately for -A- and -B-
global charakteristika_AB_long	ida			/// panel ID -A-
								idb			/// panel ID -B-
								ef43 		/// year of birth -A-
								ef44		/// year of birth -B-
								ef22		/// trade code (Gewerbekennzahl) -A-
								ef23		//  trade code (Gewerbekennzahl) -B-

*** Macro long: characteristics of the children
global kinder_long				c36116		/// year of birth 1st child
								c36216 		/// year of birth 2nd child
								c36316 		// year of birth 3rd child

*** Macro long: income (individual)
global einkuenfte_ind_long		c65101 		/// income agriculture and forestry -A-
								c65102 		/// income agriculture and forestry -B-
								c65121 		/// business income -A-
								c65122 		/// business income -B-
								c65141		/// self-employment income -A-
								c65142		/// self-employment income -B-
								c65163 		/// gross wage -A-
								c65164 		/// gross wage -B-
								c65221		/// capital income -A-
								c65222		/// capital income -B-
								c65241		/// rental income -A-
								c65242		/// rental income -B-
								c65261		/// other income -A-
								c65262		/// other income -B-

*** Macro long: tax deductions (individual)
global steuern_ind_long			c66210		/// creditable wage tax -A-
								c66211		// creditable wage tax -B-

*** new macro: commuting allowance (individual)
global pendler_ind_long			c87041		/// relevant km for commuting allowance, 1st entry -A-
								c88041		/// relevant km for commuting allowance, 1st entry -B-
								c87111		/// commuting allowance: one-way distance km, 1st entry -A-
								c88111		//  commuting allowance: one-way distance km, 1st entry -B-

*** Macro long: all relevant variables
global variables_long	 		$charakteristika_long 	 ///
								$charakteristika_AB_long ///
								$kinder_long			 ///
								$einkuenfte_ind_long	 ///
								$steuern_ind_long		 ///
								$pendler_ind_long		 //

*** Macros wide: create wide-form macros from the long-form macros (see above)
global charakteristika_wide
foreach var of global charakteristika_long {
	global charakteristika_wide $charakteristika_wide  vj*`var'
}

global charakteristika_AB_wide
foreach var of global charakteristika_AB_long {
	global charakteristika_AB_wide $charakteristika_AB_wide vj*`var'
}

global kinder_wide
foreach var of global kinder_long {
	global kinder_wide $kinder_wide  vj*`var'
}

global einkuenfte_ind_wide
foreach var of global einkuenfte_ind_long {
	global einkuenfte_ind_wide $einkuenfte_hh_wide  vj*`var'
}

global steuern_ind_wide
foreach var of global steuern_ind_long {
	global steuern_ind_wide $steuern_ind_wide  vj*`var'
}

global pendler_ind_wide
foreach var of global pendler_ind_long {
	global pendler_ind_wide $pendler_ind_wide  vj*`var'
}

global variables_wide
foreach var of global variables_long {
	global variables_wide $variables_wide  vj*`var'
}


********************************************************************************************************************
*** b. Load data set

*** Original TPP extract: folder and file name are set in config.do ($vollmaterial, $dateiname)
use 	$variables_wide							///
	using "$vollmaterial/$dateiname", clear


********************************************************************************************************************
*** c. Reshape the panel data from "wide form" to "long form"

*** Unique tax case number
gen Steuerfnr = _n

*** Rename variables (so that they are compatible with reshape)
foreach name of global variables_long {
	rename vj(##)`name' `name'(#)
}

*** Reshape the panel data from "wide form" to "long form"
reshape long $variables_long, i(Steuerfnr) j(Jahr)


********************************************************************************************************************
*** d. Adjust the format of some variables

*** Birth year variables often contain the value 0. Set to missing
foreach var of global kinder_long {
	replace `var' = . if `var' == 0
}

*** Some variables are wrongly stored as strings. Destring
*** ef7 (AGS) is NOT destringed here, because the leading zero is needed (handled in section j).
destring ida idb ef1 ef8 ef10 ef10u1 ef10u2 ef18 ef19 ef43 ef44 ef22 ef23, replace

*** Number of observations
count

*** Years + tax cases
tab Jahr
xtset Steuerfnr Jahr

replace Jahr = Jahr + 2000


********************************************************************************************************************
*** e. Sample: mothers (or couples) with their first child after 2001

gen sample_mothers = (c36116 > 2001 & c36116 !=.)
bys Steuerfnr: egen Dsample_mothers = max(sample_mothers)

keep if Dsample_mothers == 1
drop sample_mothers Dsample_mothers


********************************************************************************************************************
*** f. Dummy single

*** Dummy single (1 = single; 0 = couple; missing if ef18 and ef19 missing)
/*
		Definition of variable EF18
		1 = separate assessment
		2 = joint assessment
		3 = other assessment
		4 = widow splitting
		5 = special assessment
	*/
gen DSingle = 1 if (ef18 == 3 | ef18 == 4) &  ef18 != . 					// widows count as singles
replace DSingle = 0 if (ef18 == 1 | ef18 == 2 | ef18 ==5) &  ef18 != .
replace DSingle = 0 if ef18==. & ef19==2
replace DSingle = 1 if ef18==. & ef19==1 & ef44==. | ef18==. & ef19==1 & ef43==.

*** Dummy newly married couples
gen DHeirat = DSingle[_n-1] == 1 & DSingle == 0 & Steuerfnr[_n] == Steuerfnr[_n-1]
replace DHeirat =. if DSingle ==.

* Event: marriage
gen Hochzeitsjahr = Jahr if DHeirat== 1
*bysort Steuerfnr: egen Treat_Jahr = min(Hochzeitsjahr)
*gen Event = Jahr - Treat_Jahr

*** Identify cases in which the sex (ef8) changes:
sort Steuerfnr Jahr
tab ef8, mis
by Steuerfnr ef8, sort: gen nvals = _n == 1		// within each tax case, mark each value with 1 (only first observation)
gen temp = ef8==.								// mark missings
bysort Steuerfnr: egen ef8_mis = total(temp)	// number of missings per tax case
by Steuerfnr: replace nvals = sum(nvals)		// running sum (if two values are marked: 2 for the last observation)
by Steuerfnr: replace nvals = nvals[_N] 		// last observation of a case gives the number of values
drop temp

*** Dummy woman filing alone
* Attention: DFrau_Single is based on DSingle
* if DSingle = 0, DFrau_Single is missing and not 0

*** Men/women with unique sex and without missings
gen DFrau_Single = 0 if		DSingle == 1 &	///
				ef8_mis == 0 &				///
				nvals == 1   &				///
				ef8 == 0

replace DFrau_Single = 1 if	DSingle == 1 &	///
				ef8_mis == 0 &				///
				nvals == 1   &				///
				ef8 == 1

*** Men/women with missings, but unique sex
replace DFrau_Single = 0 if	DSingle == 1 &	///
				ef8_mis != 0 &				///
				nvals == 2   &				///
				ef8 == 0

replace DFrau_Single = 1 if	DSingle == 1 &	///
				ef8_mis != 0 &				///
				nvals == 2   &				///
				ef8 == 1

sort Steuerfnr DFrau_Single
by Steuerfnr: replace DFrau_Single = DFrau_Single[_n-1] if 	DFrau_Single == . & 	///
								DSingle == 1 &										///
								ef8_mis != 0 &										///
								nvals == 2
*** Drop helper variables
drop nvals ef8_mis

sort Steuerfnr Jahr


********************************************************************************************************************
*** g. Label the input variables

*** Characteristics
label variable ef7		"Amtlicher Gemeindeschlüssel"
label variable ef1		"Merker ESt"
label variable ef8		"Geschlecht des Antragstellers (1=weiblich)"

*** Other variables
label variable ef10	 	"Steuerklasse"
label variable ef10u1 	"Steuerklasse -A-"
label variable ef10u2 	"Steuerklasse -B-"
label variable ef18	 	"Veranlagungsart"
label variable ef19	 	"Grund-/Splittingtabelle"

*** Characteristics of the children
label variable c36116	"Geburtsdatum - 1. Kind"
label variable c36216 	"Geburtsdatum - 2. Kind"
label variable c36316 	"Geburtsdatum - 3. Kind"


********************************************************************************************************************
*** h. Generate variables for A and B
/*
*** Notes:

		Below, separate variables for men and women are created.
		Attention: the way values are recorded has changed:

		Quote from the usage concept (Nutzungskonzept): due to the change of the data basis
		(federal instead of business statistics), the assignment of some codes shifts from wave 2012
		onwards. In the federal statistics, all information on women is reported in the B codes,
		while in the earlier business statistics the values of women filing alone are reported in
		the A codes (like men filing alone). This different assignment has to be taken into
		account, especially for gender-specific analyses.

		These changes have to be taken into account!
*/

rename ida id1
rename idb id2
rename c66211 c66212
rename c66210 c66211
global var_ind id1 id2 ef43 ef44 ef22 ef23 c65101 c65102 c65121 c65122 c65141 c65142 c65163 c65164 c65221 c65222 c65241 c65242 c65261 c65262 c66211 c66212 c87041 c88041 c87111 c88111

*** Paare
/*
*** Technical notes:
	* The macro $var_ind always contains alternating values for men (A) and women (B).
	* tokenize splits the macro into locals: `1' = first variable in the macro, `2' = second variable
	* So `n1' refers to the values of men and `n2' to the values of women
*/

sort Steuerfnr Jahr
cap drop M* F*
tokenize $var_ind
local num : list sizeof global(var_ind)							// count the number of elements in the macro
forvalues n1 = 1(2)`num' {
	local n2 = `n1' + 1

	clonevar M``n1'' = ``n1'' if DSingle == 0
	replace M``n1'' = 0  if DSingle == 0  & ``n1'' == .

	clonevar F``n1'' = ``n2'' if DSingle == 0
	replace F``n1'' = 0  if DSingle == 0 & ``n2'' == .

}

*** Singles: before 2012
/*
*** Notes:
		The single filer variable is the value for -A-; before 2012 this can be a man or a
		woman. EF8 = 0: male, EF8 = 1: female
*/
tokenize $var_ind
local num : list sizeof global(var_ind)	// count the number of elements in the macro
forvalues n1 = 1(2)`num' {
	*** Male
	replace M``n1'' = ``n1'' if Jahr < 2012 & DFrau_Single == 0
	replace M``n1'' = 0      if Jahr < 2012 & DFrau_Single == 0 & ``n1'' == .

	*** Female
	replace F``n1'' = ``n1'' if Jahr < 2012 & DFrau_Single == 1
	replace F``n1'' = 0      if Jahr < 2012 & DFrau_Single == 1 & ``n1'' == .
}

*** Singles: from 2012
/*
*** Notes:
		If female: the single filer variable is the value for -B-
		If male: the single filer variable is the value for -A-
*/
tokenize $var_ind
local num : list sizeof global(var_ind)	// count the number of elements in the macro
forvalues n1 = 1(2)`num' {
	local n2 = `n1' + 1

	*** Male
	replace M``n1'' = ``n1'' if Jahr >= 2012 & DSingle == 1
	replace M``n1'' = 0      if Jahr >= 2012 & DSingle == 1 & ``n1'' == .

	*** Female
	replace F``n1'' = ``n2'' if Jahr >= 2012 & DSingle == 1
	replace F``n1'' = 0      if Jahr >= 2012 & DSingle == 1 & ``n2'' == .
}

rename Mid1 ida
rename Fid1 idb
replace ida = . if ida == 0
replace idb = . if idb == 0
drop id1 id2
replace Fef43 =. if Fef43 == 0
replace Mef43 =. if Mef43 == 0

*** Trade code: 0 means no code reported -> missing 
replace Fef22 =. if Fef22 == 0
replace Mef22 =. if Mef22 == 0

drop ef43 ef44 ef22 ef23 c65101 c65102 c65121 c65122 c65141 c65142 c65163 c65164 c65221 c65222 c65241 c65242 c65261 c65262 c66211 c66212 c87041 c88041 c87111 c88111


********************************************************************************************************************
*** j. Outcome and control variables

*** Outcome variables

* Wage tax
* creditable wage tax from 2012 in cents, convert to euros
replace Mc66211 = Mc66211/100 if Jahr > 2011
replace Fc66211 = Fc66211/100 if Jahr > 2011

* Consumer price index (wage growth)
gen vpi = 0.770 if Jahr == 2001
replace vpi = 0.781 if Jahr == 2002
replace vpi = 0.789 if Jahr == 2003
replace vpi = 0.802 if Jahr == 2004
replace vpi = 0.815 if Jahr == 2005
replace vpi = 0.828 if Jahr == 2006
replace vpi = 0.847 if Jahr == 2007
replace vpi = 0.869 if Jahr == 2008
replace vpi = 0.872 if Jahr == 2009
replace vpi = 0.881 if Jahr == 2010
replace vpi = 0.900 if Jahr == 2011
replace vpi = 0.917 if Jahr == 2012
replace vpi = 0.931 if Jahr == 2013
replace vpi = 0.940 if Jahr == 2014
replace vpi = 0.945 if Jahr == 2015
replace vpi = 0.950 if Jahr == 2016
replace vpi = 0.964 if Jahr == 2017
replace vpi = 0.981 if Jahr == 2018
replace vpi = 0.995 if Jahr == 2019
replace vpi = 1.000 if Jahr == 2020

* Gross wage, CPI-adjusted
gen Finc_labor_adj = Fc65163/vpi
gen Minc_labor_adj = Mc65163/vpi

* Net wage, CPI-adjusted
gen Finc_labornet = Fc65163-Fc66211
gen Minc_labornet = Mc65163-Mc66211

gen Finc_labornet_adj = Finc_labornet/vpi
gen Minc_labornet_adj = Minc_labornet/vpi

* Self-employment income, CPI-adjusted
gen Finc_selfempl_adj = Fc65141/vpi
gen Minc_selfempl_adj = Mc65141/vpi

* Business income, CPI-adjusted
gen Finc_busi_adj = Fc65121/vpi
gen Minc_busi_adj = Mc65121/vpi

* Agriculture and forestry income, CPI-adjusted
gen Finc_agri_adj = Fc65101/vpi
gen Minc_agri_adj = Mc65101/vpi

* Entrepreneurial income, CPI-adjusted
gen Finc_entr_adj = Finc_selfempl_adj + Finc_busi_adj + Finc_agri_adj
gen Minc_entr_adj = Minc_selfempl_adj + Minc_busi_adj + Minc_agri_adj

* Capital + rental + other income, CPI-adjusted
cap drop Finc_cap Minc_cap
gen Finc_cap_adj = (Fc65221 + Fc65241 + Fc65261) / vpi
gen Minc_cap_adj = (Mc65221 + Mc65241 + Mc65261) / vpi

*** Control variables:

*** Age of man and woman at the end of the year
gen MAlter =  Jahr - Mef43
gen FAlter =  Jahr - Fef43
replace FAlter = . if FAlter <0
replace MAlter = . if MAlter <0

* Income from other sources
gen Dotherinc = (Mc65221 > 0 & Mc65221 !=.) | (Fc65221 > 0 & Fc65221 !=.) | ///
				(Mc65241 > 0 & Mc65241 !=.) | (Fc65241 > 0 & Fc65241 !=.) | ///
				(Mc65261 > 0 & Mc65261 !=.) | (Fc65261 > 0 & Fc65261 !=.)

*** Municipality, district and federal state from the AGS (ef7) instead of bl

* Municipality code as 8-digit string with leading zero 
* ef7 may be stored as string or as number, both cases are handled
capture confirm string variable ef7
if _rc == 0 {
	gen ags = strtrim(ef7)
}
else {
	gen ags = string(ef7, "%08.0f") if ef7 != .
}
replace ags = "0" + ags if strlen(ags) == 7		// leading zero lost (Schleswig-Holstein)
count if ags != "" & (strlen(ags) != 8 | ags == "00000000")	// invalid codes (log only)
replace ags = "" if strlen(ags) != 8 | ags == "00000000"
drop ef7

* The AGS exists only from 2012. Years BEFORE the first observed AGS get the first observed AGS
* (assumption: no move). Years after the first observed AGS are not filled.

* First year with an observed AGS per tax case
gen temp_jahr = Jahr if ags != ""
bysort Steuerfnr: egen temp_firstyear = min(temp_jahr)

* AGS in this first year, copied to all years of the tax case
* (empty strings are sorted first, so the last observation holds the observed AGS)
gen temp_ags = ags if Jahr == temp_firstyear
bysort Steuerfnr (temp_ags): gen temp_ags_first = temp_ags[_N]

* Flag and fill the years before the first observed AGS
gen Dgemeinde_imputed = (ags == "" & Jahr < temp_firstyear & temp_firstyear != .)
gen ags_filled = ags
replace ags_filled = temp_ags_first if Dgemeinde_imputed == 1
drop temp_jahr temp_firstyear temp_ags temp_ags_first

* District (Kreis): first 5 digits of the AGS 
gen kreis = substr(ags_filled, 1, 5)

* Federal state: first 2 digits of the AGS (1-10 West, 11 Berlin, 12-16 East; same codes as bl before)
gen bl = real(substr(ags_filled, 1, 2))

* West dummy (based on bl from the AGS)
gen DWest = (bl <=10 & bl != .)
replace DWest = . if bl == .

sort Steuerfnr Jahr


********************************************************************************************************************
*** k. Labels for the newly generated variables

label variable Jahr 			"Steuerjahr"
label variable Steuerfnr		"Steuerfallnummer"
label variable DFrau_Single		"Single Frau (1=ja)"
label variable DSingle			"Single (1=ja)"
label variable Fc65101 			"Einkünfte aus Land- und Forstwirtschaft -Frau-"
label variable Fc65121 			"Einkünfte aus Gewerbebetrieb -Frau-"
label variable Fc65141			"Einkünfte aus selbständiger Arbeit -Frau-"
label variable Fc65163    		"Bruttoarbeitslohn -Frau-"
label variable Mc65101 			"Einkünfte aus Land- und Forstwirtschaft -Mann-"
label variable Mc65121 			"Einkünfte aus Gewerbebetrieb -Mann-"
label variable Mc65141			"Einkünfte aus selbständiger Arbeit -Mann-"
label variable Mc65163    		"Bruttoarbeitslohn -Mann-"
label variable MAlter			"Alter zum Stichtag des Jahres Mann"
label variable FAlter			"Alter zum Stichtag des Jahres Frau"
label variable Mef43 			"Geburtsdatum Mann"
label variable Fef43 			"Geburtsdatum Frau"
label variable Mc66211			"Anzurechnende LSt -Mann-"
label variable Fc66211			"Anzurechnende LSt -Frau-"
label variable DWest			"Dummy Westdeutschland"

label variable Mef22				"Gewerbekennzahl -Mann-"
label variable Fef22				"Gewerbekennzahl -Frau-"
label variable Mc87041				"Maßgebl. KM für E-Pauschale, 1. Eintr. -Mann-"
label variable Fc87041				"Maßgebl. KM für E-Pauschale, 1. Eintr. -Frau-"
label variable Mc87111				"Entfernungspauschale: einfache Entf. km (1. Eintr.) -Mann-"
label variable Fc87111				"Entfernungspauschale: einfache Entf. km (1. Eintr.) -Frau-"
label variable ags					"Amtlicher Gemeindeschlüssel (ab 2012, wie beobachtet)"
label variable ags_filled			 "AGS, Jahre vor erster Beobachtung mit erstem AGS aufgefüllt"
label variable Dgemeinde_imputed	"AGS in diesem Jahr rückwirkend aufgefüllt (1=ja)"
label variable kreis				"Kreisschlüssel (5-stellig, aus AGS)"
label variable bl					"Bundesland (aus AGS)"
label variable Finc_labor_adj	"Bruttoeinkommen Lohn inflationsbereinigt -Frau"
label variable Minc_labor_adj	"Bruttoeinkommen Lohn inflationsbereinigt -Mann"
label variable Finc_labornet_adj	"Nettoeinkommen Lohn inflationsbereinigt -Frau"
label variable Minc_labornet_adj	"Nettoeinkommen Lohn inflationsbereinigt -Mann"
label variable Finc_selfempl_adj "Einkommen aus selbstständiger Arbeit -Frau"
label variable Minc_selfempl_adj "Einkommen aus selbstständiger Arbeit -Mann"
label variable Finc_busi_adj "Einkommen aus Gewerbe -Frau"
label variable Minc_busi_adj "Einkommen aus Gewerbe -Mann"
label variable Finc_agri_adj "Einkommen aus Land- und Forstwirtschaft -Frau"
label variable Minc_agri_adj "Einkommen aus Land- und Forstwirtschaft -Mann"
label variable Finc_entr_adj "Summe Einkommen aus selbstständiger Arbeit, Gewerbe, Land- und Forstwirtschaft -Frau"
label variable Minc_entr_adj "Summe Einkommen aus selbstständiger Arbeit, Gewerbe, Land- und Forstwirtschaft -Mann"

*** xtset data
xtset Steuerfnr Jahr

*** Compress data
compress

*** Save data
save "$arbeitsdatenpfad/tpp_2001_2018_clean_Vollerhebung_ags", replace

exit
