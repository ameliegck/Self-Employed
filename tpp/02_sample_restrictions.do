********************************************************************************************************************
*** Child Penalties: Sample restrictions
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           02_sample_restrictions.do
*** Created:           07 July 2026
*** Last updated:      10 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Restricts the sample to mothers with a first birth between 2002 and 2018 (event time -10 to +10) and
***   creates event time, marital status, sample splits and yearly income-type dummies (labor,
***   self-employment, business, agriculture, capital, main income source) for the estimation.
***
*** STRUCTURE
***   a) Load data set
***   b) Restrict sample (birth years of the children, mothers with first birth 2002-2018), married/single
***   c) Event time
***   d) Self-employed in t-2 to t=0
***   e) Married in birth and pre-birth year
***   f) Sample split indicators
***   g) Yearly income dummies, income sums, observed-in-data indicators, age difference, female income share,
***   main income source, becoming self-employed
***   h) Main income type in the pre-birth year
***   B) Regression samples: balanced panels t-2 to t+5 (p5) and t-2 to t+4 (p4), save
***
*** INPUT DATA
***	  $arbeitsdatenpfad/tpp_2001_2018_clean_Vollerhebung_ags.dta   (from 01_prepare_tpp_2018_Vollerhebung.do)
*** OUTPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced_ags.dta           (balanced t-2 to t+5, all event times -10 to +10)
***   $arbeitsdatenpfad/reg_sample_balanced_p4_ags.dta        (balanced t-2 to t+4, all event times -10 to +10)
***	
*** OUTPUT FOR RELEASE
***   NO. Data preparation only. The log contains frequency tables (tab), not for release.
***
*** NOTES
***   - Section 3 (DMarried_pre2, DSingle_pre2, DMarried_pre1, DSingle_pre1) and section 4 (DMearnsmore) use
***     event_time == 8 / 9, but event_time is only shifted by +10 later in part B. At that point event_time
***     runs from -10 to 10, so 8/9 are post-birth years, not t-2/t-1. Kept as is to reproduce the results.
***   - d_Fmainbusi / d_Fmainselfemp (and the male versions) are replaced "if d_Fmainbusi == 1", i.e. they
***     refer to themselves and are always 0. Hence DPreSEInc, DPreBusiInc (and _M) are always 0 here; they
***     are corrected in 02c_regsample_variables.do.
***
*** VARIABLES USED (created in earlier do-files or raw data)
***   Variable               Description                                                                Source
***   bl                     Federal state (from AGS, filled backwards before 2012)                     01_prepare_tpp_2018_Vollerhebung
***   gemeindeschluessel     AGS as observed (8-digit string, from 2012)                                01_prepare_tpp_2018_Vollerhebung
***   gemeindeschluessel_filled AGS filled backwards with first observed AGS                            01_prepare_tpp_2018_Vollerhebung
***   Dgemeinde_imputed      AGS filled backwards in this year                                          01_prepare_tpp_2018_Vollerhebung
***   kreis                  District code (first 5 digits of AGS)                                      01_prepare_tpp_2018_Vollerhebung
***   Mef22 / Fef22          Trade code man / woman                                                     01_prepare_tpp_2018_Vollerhebung
***   Mc87041 / Fc87041      Relevant km for commuting allowance man / woman                            01_prepare_tpp_2018_Vollerhebung
***   Mc87111 / Fc87111      Commuting allowance: one-way distance km man / woman                       01_prepare_tpp_2018_Vollerhebung
***   c36116                 Year of birth 1st child                                                    TPP raw data
***   c36216                 Year of birth 2nd child                                                    TPP raw data
***   c36316                 Year of birth 3rd child                                                    TPP raw data
***   D11                    Tax class combination 1/1 in marriage year                                 01_prepare_tpp_2018_Vollerhebung
***   D35                    Tax class combination 3/5                                                  01_prepare_tpp_2018_Vollerhebung
***   D44                    Tax class combination 4/4                                                  01_prepare_tpp_2018_Vollerhebung
***   D53                    Tax class combination 5/3                                                  01_prepare_tpp_2018_Vollerhebung
***   DF3                    Tax class combination ./3                                                  01_prepare_tpp_2018_Vollerhebung
***   DF4                    Tax class combination ./4                                                  01_prepare_tpp_2018_Vollerhebung
***   DHeirat                Newly married couple in this year                                          01_prepare_tpp_2018_Vollerhebung
***   DM3                    Tax class combination 3/.                                                  01_prepare_tpp_2018_Vollerhebung
***   DM4                    Tax class combination 4/.                                                  01_prepare_tpp_2018_Vollerhebung
***   Dmissingtaxclass       No tax class reported                                                      01_prepare_tpp_2018_Vollerhebung
***   Dotherinc              Any capital/rental/other income in household                               01_prepare_tpp_2018_Vollerhebung
***   DSingle                Single filer (1 = yes, 0 = couple)                                         01_prepare_tpp_2018_Vollerhebung
***   DWest                  West Germany                                                               01_prepare_tpp_2018_Vollerhebung
***   ef1                    Income tax flag (Merker ESt)                                               TPP raw data
***   ef10                   Tax class combination (until 2011)                                         TPP raw data
***   ef19                   Basic/splitting tariff (1 = basic, 2 = splitting)                          TPP raw data
***   FAlter                 Age woman at end of year                                                   01_prepare_tpp_2018_Vollerhebung
***   Fc65101                Income agriculture/forestry woman                                          01_prepare_tpp_2018_Vollerhebung
***   Fc65121                Business income woman                                                      01_prepare_tpp_2018_Vollerhebung
***   Fc65141                Self-employment income woman                                               01_prepare_tpp_2018_Vollerhebung
***   Fc65163                Gross wage woman                                                           01_prepare_tpp_2018_Vollerhebung
***   Fc65221                Capital income woman                                                       01_prepare_tpp_2018_Vollerhebung
***   Fc65241                Rental income woman                                                        01_prepare_tpp_2018_Vollerhebung
***   Fc65261                Other income woman                                                         01_prepare_tpp_2018_Vollerhebung
***   Fc66211                Creditable wage tax woman (EUR)                                            01_prepare_tpp_2018_Vollerhebung
***   Finc_agri_adj          Agriculture income woman, CPI-adjusted                                     01_prepare_tpp_2018_Vollerhebung
***   Finc_busi_adj          Business income woman, CPI-adjusted                                        01_prepare_tpp_2018_Vollerhebung
***   Finc_cap_adj           Capital + rental + other income woman, CPI-adjusted                        01_prepare_tpp_2018_Vollerhebung
***   Finc_entr_adj          Entrepreneurial income woman (self-empl. + business + agri), CPI-adjusted  01_prepare_tpp_2018_Vollerhebung
***   Finc_labor_adj         Gross wage woman, CPI-adjusted                                             01_prepare_tpp_2018_Vollerhebung
***   Finc_labornet_adj      Net wage woman, CPI-adjusted                                               01_prepare_tpp_2018_Vollerhebung
***   Finc_selfempl_adj      Self-employment income woman, CPI-adjusted                                 01_prepare_tpp_2018_Vollerhebung
***   FSteuerklasse          Tax class woman                                                            01_prepare_tpp_2018_Vollerhebung
***   Hochzeitsjahr          Year of marriage                                                           01_prepare_tpp_2018_Vollerhebung
***   Jahr                   Tax year                                                                   01_prepare_tpp_2018_Vollerhebung
***   MAlter                 Age man at end of year                                                     01_prepare_tpp_2018_Vollerhebung
***   Mc65101                Income agriculture/forestry man                                            01_prepare_tpp_2018_Vollerhebung
***   Mc65121                Business income man                                                        01_prepare_tpp_2018_Vollerhebung
***   Mc65141                Self-employment income man                                                 01_prepare_tpp_2018_Vollerhebung
***   Mc65163                Gross wage man                                                             01_prepare_tpp_2018_Vollerhebung
***   Mc65221                Capital income man                                                         01_prepare_tpp_2018_Vollerhebung
***   Mc65241                Rental income man                                                          01_prepare_tpp_2018_Vollerhebung
***   Mc65261                Other income man                                                           01_prepare_tpp_2018_Vollerhebung
***   Mc66211                Creditable wage tax man (EUR)                                              01_prepare_tpp_2018_Vollerhebung
***   Minc_agri_adj          Agriculture income man, CPI-adjusted                                       01_prepare_tpp_2018_Vollerhebung
***   Minc_busi_adj          Business income man, CPI-adjusted                                          01_prepare_tpp_2018_Vollerhebung
***   Minc_cap_adj           Capital + rental + other income man, CPI-adjusted                          01_prepare_tpp_2018_Vollerhebung
***   Minc_entr_adj          Entrepreneurial income man (self-empl. + business + agri), CPI-adjusted    01_prepare_tpp_2018_Vollerhebung
***   Minc_labor_adj         Gross wage man, CPI-adjusted                                               01_prepare_tpp_2018_Vollerhebung
***   Minc_labornet_adj      Net wage man, CPI-adjusted                                                 01_prepare_tpp_2018_Vollerhebung
***   Minc_selfempl_adj      Self-employment income man, CPI-adjusted                                   01_prepare_tpp_2018_Vollerhebung
***   MSteuerklasse          Tax class man                                                              01_prepare_tpp_2018_Vollerhebung
***   Steuerfnr              Tax case ID (row number of wide data)                                      01_prepare_tpp_2018_Vollerhebung
***   Steuerklassenkombination Tax class combination of the couple                                        01_prepare_tpp_2018_Vollerhebung
***   vpi                    Consumer price index (base 2020 = 1)                                       01_prepare_tpp_2018_Vollerhebung
***
*** VARIABLES GENERATED IN THIS FILE
***   Variable               Description
***   Finc_pluscap           Wage + entrepr. + capital income woman, CPI-adjusted
***   Minc_pluscap           Wage + entrepr. + capital income man, CPI-adjusted
***   by_child1              Birth year 1st child (min. over panel)
***   by_child2              Birth year 2nd child
***   by_child3              Birth year 3rd child
***   married                Couple status over panel (1 = always married, 0 = always single, 2 = changes)
***   single                 Always single over panel (1 = yes)
***   DMarried               Not always single
***   event_time             Years relative to birth of 1st child
***   DFselfempl             Woman has entrepreneurial income in t-2 to t=0
***   DMselfempl             Man has entrepreneurial income in t-2 to t=0
***   DMnotselfempl          Man without entrepreneurial income in t-2 to t=0
***   DMarriedBirth          Married in birth year
***   DSingleBirth           Not married in birth year
***   DMarriedPrebirth       Married in pre-birth year
***   DSinglePrebirth        Not married in pre-birth year
***   DSampleAll             Sample: all mothers
***   DSampleMarried         Sample: married at birth
***   DSampleSingle          Sample: not married at birth
***   DSampleMselfempl       Sample: married, husband self-employed
***   DSampleMnotselfempl    Sample: married, husband not self-employed
***   d_Fonlyentrinc         Woman: only entrepreneurial income (yearly)
***   d_Fonlyselfempl        Woman: only self-employment income
***   d_Fonlybusi            Woman: only business income
***   d_Fonlyagri            Woman: only agriculture income
***   d_Fonlylabor           Woman: only wage income
***   d_Fmixedentrinc        Woman: wage + entrepreneurial income
***   d_Fmixedselfempl       Woman: wage + self-employment income
***   d_Fmixedbusi           Woman: wage + business income
***   d_Fmixedagri           Woman: wage + agriculture income
***   d_Monlyentrinc         Man: only entrepreneurial income (yearly)
***   d_Monlyselfempl        Man: only self-employment income
***   d_Monlybusi            Man: only business income
***   d_Monlyagri            Man: only agriculture income
***   d_Monlylabor           Man: only wage income
***   d_Mmixedentrinc        Man: wage + entrepreneurial income
***   d_Mmixedselfempl       Man: wage + self-employment income
***   d_Mmixedbusi           Man: wage + business income
***   d_Mmixedagri           Man: wage + agriculture income
***   d_Fotherinc            Woman: positive capital/rental/other income
***   d_Motherinc            Man: positive capital/rental/other income
***   Finc                   Wage + entrepreneurial income woman, CPI-adjusted
***   Minc                   Wage + entrepreneurial income man, CPI-adjusted
***   d_Fnoinc               Woman: no income
***   d_Mnoinc               Man: no income
***   FinData                Woman observed in data this year
***   MinData                Man observed in data this year
***   agediff                Age difference man - woman
***   Finc_share             Female share of couple income
***   DFonlySE               Woman only entrepreneurial income in t-1 and t=0
***   DMonlySE               Man only entrepreneurial income in t-1 and t=0
***   dist_wed_child         Years between marriage and 1st birth
***   d_Fmainlabor           Woman: main income is wage
***   d_Fmainentr            Woman: main income is entrepreneurial
***   d_Fmaincap             Woman: main income is capital
***   d_Mmainlabor           Man: main income is wage
***   d_Mmainentr            Man: main income is entrepreneurial
***   Fhelper                Sum capital + rental + other income woman (helper)
***   Mhelper                Sum capital + rental + other income man (helper)
***   Fmainincome            Main income woman (1 wage, 2 entrepr., 3 capital, 4 none)
***   Mmainincome            Main income man (1 wage, 2 entrepr., 3 capital, 4 none)
***   d_FbecomesSE           Woman becomes self-employed this year (first time)
***   d_MbecomesSE           Man becomes self-employed this year (first time)
***   DPreEntrInc            Woman: main income entrepreneurial in pre-birth year
***   DPreLaborInc           Woman: main income wage in pre-birth year
***   DPreCapInc             Woman: main income capital in pre-birth year
***   DPreNoInc              Woman: no income in pre-birth year
********************************************************************************************************************

********************************************************************************************************************
*** a. Data set

* Use only the necessary variables so that the data set is as small as possible
* Years: 2002-2018

use Jahr Steuerfnr bl ef19 ef1 ef10 DSingle Mc65163 Mc65141 Mc65121 Mc65101 Mc65221 Mc65241 Mc65261 Fc65163 Fc65221 Fc65241 Fc65261 Finc_labor_adj Minc_labor_adj ///
	Finc_labornet_adj Minc_labornet_adj Finc_selfempl_adj Minc_selfempl_adj Finc_busi_adj Minc_busi_adj ///
	Finc_agri_adj Minc_agri_adj Finc_entr_adj Minc_entr_adj  Finc_cap_adj Minc_cap_adj Mc66211 Fc66211 ///
	MAlter FAlter Hochzeitsjahr DWest Dotherinc ///
	DHeirat Fc65101 Fc65121 Fc65141 c36116 c36216 c36316 vpi ///
	ags ags_filled Dgemeinde_imputed kreis ///
	Mef22 Fef22 Mc87041 Fc87041 Mc87111 Fc87111 ///
	if Jahr <= 2018 & Jahr > 2001 using "$arbeitsdatenpfad/tpp_2001_2018_clean_Vollerhebung_ags.dta", clear


********************************************************************************************************************
*** b. Restrict sample

*** Birth year of children 1-3
gen by_child1 = c36116
destring by_child1, replace
sort Steuerfnr Jahr
by Steuerfnr: ereplace by_child1 = min(by_child1)

gen by_child2 = c36216
destring by_child2, replace
sort Steuerfnr Jahr
by Steuerfnr: ereplace by_child2 = min(by_child2)

gen by_child3 = c36316
destring by_child3, replace
sort Steuerfnr Jahr
by Steuerfnr: ereplace by_child3 = min(by_child3)

drop c36116 c36216 c36316

*** Order not always correct (2nd child older than 1st etc.)
gen temp_dropper = (by_child2 < by_child1 & by_child2 != .)
bys Steuerfnr: egen temp_dropper_sample = max(temp_dropper)
tab temp_dropper_sample
drop if temp_dropper_sample == 1
cap drop temp*

*** Only mothers with first birth between 2002 and 2018
cap drop sample_mothers Dsample_mothers
gen sample_mothers = (by_child1 > 2001 & by_child1 <= 2018 & by_child1 !=.)
bys Steuerfnr: egen Dsample_mothers = max(sample_mothers)

keep if Dsample_mothers == 1

*** Keep only years until 2018
keep if Jahr <= 2018

*** Generate married / single variables but KEEP ALL WOMEN
* married: 1 = always joint (splitting) tariff, 0 = always basic tariff, 2 = changes over the panel
gen married = .
foreach x in min max {
	tempvar store`x'
	bys Steuerfnr: egen `store`x'' = `x'(ef19)
}
bys Steuerfnr: replace married = 1 if `storemin'==`storemax' & `storemin'==2
bys Steuerfnr: replace married = 0 if `storemin'==`storemax' & `storemin'==1
bys Steuerfnr: replace married = 2 if `storemin'!=`storemax'

* single: 1 = always basic tariff, 0 otherwise
gen single = .
bys Steuerfnr: replace single = 1 if `storemin'==`storemax' & `storemin'==1
bys Steuerfnr: replace single = 0 if `storemin'==`storemax' & `storemin'==2
bys Steuerfnr: replace single = 0 if `storemin'!=`storemax'

gen DMarried = (single == 0)


********************************************************************************************************************
*** c. Event time

gen event_time = Jahr - by_child1
keep if inrange(event_time, -10, 10) // keep ten years before and after the birth of the first child


********************************************************************************************************************
*** d. Self-employed in t-2 to t=0
cap drop DFselfempl DMselfempl DMnotselfempl
gen DFselfempl = (Finc_entr_adj !=. & Finc_entr_adj !=0 & inrange(event_time,-2,0))
replace DFselfempl = . if Finc_entr_adj ==.
bys Steuerfnr: ereplace DFselfempl = max(DFselfempl)

gen DMselfempl = (Minc_entr_adj !=. & Minc_entr_adj !=0 & inrange(event_time,-2,0))
replace DMselfempl = . if Minc_entr_adj ==.
bys Steuerfnr: ereplace DMselfempl = max(DMselfempl)

gen DMnotselfempl = (DMselfempl==0)


********************************************************************************************************************
*** e. Married in the birth year and the pre-birth year
cap drop DMarriedBirth

* Married in birth year
gen DMarriedBirth = (DSingle == 0 & by_child1 == Jahr)
replace DMarriedBirth = . if DSingle == .
replace DMarriedBirth = 1 if DMarriedBirth == . & Hochzeitsjahr <= by_child1
bys Steuerfnr: ereplace DMarriedBirth = max(DMarriedBirth)

gen DSingleBirth = 0
replace DSingleBirth = 1 if DMarriedBirth == 0

* Married in pre-birth year
gen DMarriedPrebirth = (DSingle == 0 & by_child1 == Jahr + 1)
replace DMarriedPrebirth = . if DSingle == .
replace DMarriedPrebirth = 1 if DMarriedPrebirth == . & Hochzeitsjahr <= by_child1
bys Steuerfnr: ereplace DMarriedPrebirth = max(DMarriedPrebirth)

gen DSinglePrebirth = 0
replace DSinglePrebirth = 1 if DMarriedPrebirth == 0


********************************************************************************************************************
*** f. Sample split indicators

gen DSampleAll = 1

gen DSampleMarried = DMarriedBirth
replace DSampleMarried = 0 if DSampleMarried != 1
bys Steuerfnr: ereplace DSampleMarried = max(DSampleMarried)

gen DSampleSingle = 1
replace DSampleSingle = 0 if DSampleMarried == 1


********************************************************************************************************************
*** g. Yearly income dummies, female income share, age difference

// only entr income	FEMALE
gen d_Fonlyentrinc = 0
replace d_Fonlyentrinc = 1 if Finc_entr_adj != 0 & Finc_labor_adj == 0  & Finc_entr_adj != .
replace d_Fonlyentrinc = 1 if Finc_entr_adj != 0 & Finc_labor_adj == . & Finc_entr_adj != .

// only self-employment income FEMALE
gen d_Fonlyselfempl = 0
replace d_Fonlyselfempl = 1 if Finc_selfempl_adj != 0 & Finc_labor_adj == 0 & Finc_selfempl_adj != .
replace d_Fonlyselfempl = 1 if Finc_selfempl_adj != 0 & Finc_labor_adj == . & Finc_selfempl_adj != .

// only business income FEMALE
gen d_Fonlybusi = 0
replace d_Fonlybusi = 1 if Finc_busi_adj != 0 & Finc_labor_adj == 0 & Finc_busi_adj != .
replace d_Fonlybusi = 1 if Finc_busi_adj != 0 & Finc_labor_adj == . & Finc_busi_adj != .

// only agriculture income FEMALE
gen d_Fonlyagri = 0
replace d_Fonlyagri = 1 if Finc_agri_adj != 0 & Finc_labor_adj == 0 & Finc_agri_adj != .
replace d_Fonlyagri = 1 if Finc_agri_adj != 0 & Finc_labor_adj == . & Finc_agri_adj != .

// only wage income	FEMALE
gen d_Fonlylabor = 0
replace d_Fonlylabor = 1 if Finc_labor_adj != 0 & Finc_labor_adj != . & Finc_entr_adj == 0

// mixed labor-entr income FEMALE
gen d_Fmixedentrinc = 0
replace d_Fmixedentrinc = 1 if Finc_entr_adj != 0 & Finc_labor_adj != 0 & Finc_entr_adj != .

// mixed labor-self-employment income FEMALE
gen d_Fmixedselfempl = 0
replace d_Fmixedselfempl = 1 if Finc_selfempl_adj != 0 & Finc_labor_adj != 0 & Finc_selfempl_adj != .

// mixed labor-business income FEMALE
gen d_Fmixedbusi = 0
replace d_Fmixedbusi = 1 if Finc_busi_adj != 0 & Finc_labor_adj != 0 & Finc_busi_adj != .

// mixed labor-agriculture income FEMALE
gen d_Fmixedagri = 0
replace d_Fmixedagri = 1 if Finc_agri_adj != 0 & Finc_labor_adj != 0 & Finc_agri_adj != .

// only entr income	MALE
gen d_Monlyentrinc = 0
replace d_Monlyentrinc = 1 if Minc_entr_adj != 0 & Minc_labor_adj == 0 & Minc_entr_adj != .
replace d_Monlyentrinc = 1 if Minc_entr_adj != 0 & Minc_labor_adj == . & Minc_entr_adj != .

// only self-employment income MALE
gen d_Monlyselfempl = 0
replace d_Monlyselfempl = 1 if Minc_selfempl_adj != 0 & Minc_labor_adj == 0 & Minc_selfempl_adj != .
replace d_Monlyselfempl = 1 if Minc_selfempl_adj != 0 & Minc_labor_adj == . & Minc_selfempl_adj != .

// only business income MALE
gen d_Monlybusi = 0
replace d_Monlybusi = 1 if Minc_busi_adj != 0 & Minc_labor_adj == 0 & Minc_busi_adj != .
replace d_Monlybusi = 1 if Minc_busi_adj != 0 & Minc_labor_adj == . & Minc_busi_adj != .

// only agriculture income MALE
gen d_Monlyagri = 0
replace d_Monlyagri = 1 if Minc_agri_adj != 0 & Minc_labor_adj == 0 & Minc_agri_adj != .
replace d_Monlyagri = 1 if Minc_agri_adj != 0 & Minc_labor_adj == . & Minc_agri_adj != .

// only wage income	MALE
gen d_Monlylabor = 0
replace d_Monlylabor = 1 if Minc_labor_adj != 0 & Minc_labor_adj != . & Minc_entr_adj == 0

// mixed labor-entr income MALE
gen d_Mmixedentrinc = 0
replace d_Mmixedentrinc = 1 if Minc_entr_adj != 0 & Minc_labor_adj != 0 & Minc_entr_adj != .

// mixed labor-self-employment income MALE
gen d_Mmixedselfempl = 0
replace d_Mmixedselfempl = 1 if Minc_selfempl_adj != 0 & Minc_labor_adj != 0 & Minc_selfempl_adj != .

// mixed labor-business income MALE
gen d_Mmixedbusi = 0
replace d_Mmixedbusi = 1 if Minc_busi_adj != 0 & Minc_labor_adj != 0 & Minc_busi_adj != .

// mixed labor-agriculture income MALE
gen d_Mmixedagri = 0
replace d_Mmixedagri = 1 if Minc_agri_adj != 0 & Minc_labor_adj != 0 & Minc_agri_adj != .

// other income FEMALE (capital, rental, other)

gen d_Fotherinc = ((Fc65221 > 0 & Fc65221 !=.) | ///
				(Fc65241 > 0 & Fc65241 !=.) | ///
				(Fc65261 > 0 & Fc65261 !=.)) & (Fc65221 + Fc65241 + Fc65261) > 0

// other income MALE (capital, rental, other)

gen d_Motherinc = ((Mc65221 > 0 & Mc65221 !=.) | ///
				(Mc65241 > 0 & Mc65241 !=.) | ///
				(Mc65261 > 0 & Mc65261 !=.)) & (Mc65221 + Mc65241 + Mc65261) > 0

// female and male income sum
gen Finc = Finc_entr_adj + Finc_labor_adj
gen Minc = Minc_entr_adj + Minc_labor_adj

// income incl. capital income
gen Finc_pluscap = Finc + Finc_cap_adj
gen Minc_pluscap = Minc + Minc_cap_adj

// no income FEMALE
gen d_Fnoinc = 0
replace d_Fnoinc = 1 if d_Fonlyentrinc == 0 & d_Fonlyselfempl == 0 & d_Fonlybusi == 0 & d_Fonlyagri == 0 & d_Fonlylabor == 0 & d_Fmixedentrinc == 0 & d_Fmixedselfempl == 0 & d_Fmixedbusi == 0 & d_Fmixedagri == 0  & d_Fotherinc == 0
replace d_Fnoinc = 1 if Finc == 0

// no income MALE
gen d_Mnoinc = 0
replace d_Mnoinc = 1 if d_Monlyentrinc == 0 & d_Monlyselfempl == 0 & d_Monlybusi == 0 & d_Monlyagri == 0 & d_Monlylabor == 0 & d_Mmixedentrinc == 0 & d_Mmixedselfempl == 0 & d_Mmixedbusi == 0 & d_Mmixedagri == 0  & d_Motherinc == 0
replace d_Mnoinc = 1 if Minc == 0

// indicator if man or woman is in the data in that year

// either age or income must be filled in, or income splitting is used

gen temp = 0
replace temp = 1 if MAlter ==. & FAlter ==. & Minc == . & Finc == .

gen FinData = 1
replace FinData = 0 if FAlter == . & Finc == . & d_Fotherinc == 0 & ef19 == 1
replace FinData = 0 if FAlter == . & Finc == . & d_Fotherinc == 0 & ef19 == .
replace FinData = 0 if temp == 1

gen MinData = 1
replace MinData = 0 if MAlter == . & Minc == . & d_Motherinc == 0 & ef19 == 1
replace MinData = 0 if MAlter == . & Minc == . & d_Motherinc == 0 & ef19 == .
replace MinData = 0 if temp == 1

drop temp

// set indicators to missing if there is no information in that year

replace d_Fonlyentrinc = . if Finc == .
replace d_Fonlyselfempl = . if Finc == .
replace d_Fonlybusi = . if Finc == .
replace d_Fonlyagri = . if Finc == .
replace d_Fonlylabor = . if Finc == .
replace d_Fmixedentrinc = . if Finc == .
replace d_Fmixedselfempl = . if Finc == .
replace d_Fmixedbusi = . if Finc == .
replace d_Fmixedagri = . if Finc == .
replace d_Fnoinc = . if Finc == .	& FinData == 0 // set to missing if reason for no income is that person not observed in data

replace d_Monlyentrinc = . if Minc == .
replace d_Monlyselfempl = . if Minc == .
replace d_Monlybusi = . if Minc == .
replace d_Monlyagri = . if Minc == .
replace d_Monlylabor = . if Minc == .
replace d_Mmixedentrinc = . if Minc == .
replace d_Mmixedselfempl = . if Minc == .
replace d_Mmixedbusi = . if Minc == .
replace d_Mmixedagri = . if Minc == .
replace d_Mnoinc = . if Minc == . & MinData == 0 // set to missing if reason for no income is that person drops out of data


// age difference
gen agediff = MAlter-FAlter

// female income share
gen Finc_share = (Finc/(Minc + Finc))

*** dummy if woman / man only has entrepreneurial income in the pre-birth year AND the birth year
sort Steuerfnr event_time

gen DFonlySE = 0
replace DFonlySE = 1 if d_Fonlyentrinc == 1 & event_time == -1
replace DFonlySE = 1 if d_Fonlyentrinc == 1 & event_time == 0
replace DFonlySE = -100 if Finc == . & event_time == -1
replace DFonlySE = -100 if Finc == . & event_time == 0
bys Steuerfnr: ereplace DFonlySE = total(DFonlySE)
replace DFonlySE = . if DFonlySE < 0
replace DFonlySE = 0 if DFonlySE == 1
replace DFonlySE = 1 if DFonlySE == 2

gen DMonlySE = 0
replace DMonlySE = 1 if d_Monlyentrinc == 1 & event_time == -1
replace DMonlySE = 1 if d_Monlyentrinc == 1 & event_time == 0
replace DMonlySE = -100 if Minc == . & event_time == -1
replace DMonlySE = -100 if Minc == . & event_time == 0
bys Steuerfnr: ereplace DMonlySE = total(DMonlySE)
replace DMonlySE = . if DMonlySE < 0
replace DMonlySE = 0 if DMonlySE == 1
replace DMonlySE = 1 if DMonlySE == 2

*** set all dummies to missing if the spouses are not observed in both years
gen temp = 0
replace temp = 1 if event_time == -1
replace temp = 1 if event_time == 0
bys Steuerfnr: ereplace temp = total(temp)

replace DFonlySE = . if temp != 2
replace DMonlySE = . if temp != 2

replace DFonlySE = . if Finc == .
replace DMonlySE = . if Minc == .


* dummies for the main income source (labor, entrepreneurial, no income)

// women
gen d_Fmainlabor = 0
replace d_Fmainlabor = 1 if d_Fonlylabor == 1 |	d_Fmixedentrinc == 1 & Finc_labor_adj > Finc_entr_adj
replace d_Fmainlabor = . if FinData == .

gen d_Fmainentr = 0
replace d_Fmainentr = 1 if d_Fonlyentrinc == 1 |	d_Fmixedentrinc == 1 & Finc_labor_adj <= Finc_entr_adj
replace d_Fmainentr = . if FinData == .

gen d_Fmainbusi = 0
replace d_Fmainbusi = 1 if d_Fmainentr == 1 &  Finc_busi_adj >= Finc_selfempl_adj
replace d_Fmainbusi = . if FinData == .

gen d_Fmainselfemp = 0
replace d_Fmainselfemp = 1 if d_Fmainentr == 1 &  Finc_busi_adj < Finc_selfempl_adj
replace d_Fmainselfemp = . if FinData == .

tab d_Fmainlabor, m
tab d_Fmainentr, m
tab d_Fmainbusi, m
tab d_Fmainselfemp, m
tab d_Fnoinc, m

// men
gen d_Mmainlabor = 0
replace d_Mmainlabor = 1 if d_Monlylabor == 1 |	d_Mmixedentrinc == 1 & Minc_labor_adj > Minc_entr_adj
replace d_Mmainlabor = . if MinData == .

gen d_Mmainentr = 0
replace d_Mmainentr = 1 if d_Monlyentrinc == 1 |	d_Mmixedentrinc == 1 & Minc_labor_adj <= Minc_entr_adj
replace d_Mmainentr = . if MinData == .

gen d_Mmainbusi = 0
replace d_Mmainbusi = 1 if d_Mmainentr == 1 &  Minc_busi_adj >= Minc_selfempl_adj
replace d_Mmainbusi = . if MinData == .

gen d_Mmainselfemp = 0
replace d_Mmainselfemp = 1 if d_Mmainentr == 1 &  Minc_busi_adj < Minc_selfempl_adj
replace d_Mmainselfemp = . if MinData == .

tab d_Mmainlabor, m
tab d_Mmainentr, m
tab d_Mmainbusi, m
tab d_Mmainselfemp, m
tab d_Mnoinc, m

// group variables: main income source
gen Fmainincome = .
replace Fmainincome = 1 if d_Fmainlabor == 1
replace Fmainincome = 2 if d_Fmainentr == 1
replace Fmainincome = 3 if Finc_cap_adj > Finc  & Finc_busi_adj >= 0 & Finc_selfempl_adj >= 0 & Finc_agri_adj >= 0 // keeps them in SE or Labor income groups if income is negative (especially relevant for businesses) but keeps them out of no income at all if they have other income
replace Fmainincome = 3 if Finc == . & Finc_cap_adj != 0 & Finc_cap_adj != . // also if no other income reported
replace Fmainincome = 4 if d_Fnoinc == 1 |d_Fnoinc == 1 & d_Fotherinc == 1 & Finc_cap_adj < 500 // no income; also no income if other income is only source of income and below 500 Euros

gen Mmainincome = .
replace Mmainincome = 1 if d_Mmainlabor == 1 // wage income
replace Mmainincome = 2 if d_Mmainentr == 1 // entrepreuneurial income (busi, se, agri or combination of that)
replace Mmainincome = 3 if Minc_cap_adj > Minc & Minc_busi_adj >= 0 & Minc_selfempl_adj >= 0 & Minc_agri_adj >= 0   // other income (capital...) but only main income if no loss in other sources
replace Mmainincome = 3 if Minc == . & Minc_cap_adj != 0 & Minc_cap_adj != . // also if no other income reported
replace Mmainincome = 4 if d_Mnoinc == 1 | d_Mnoinc == 1 & d_Motherinc == 1 & Minc_cap_adj < 500 // no income; also no income if other income is only source of income and below 500 Euros

replace d_Fmainlabor = 0 if Fmainincome != 1
replace d_Fmainlabor = 1 if Fmainincome == 1
replace d_Fmainentr = 0 if Fmainincome != 2
replace d_Fmainentr = 1 if Fmainincome == 2
gen d_Fmaincap = .
replace d_Fmaincap = 0 if Fmainincome != 3
replace d_Fmaincap = 1 if Fmainincome == 3
replace d_Fnoinc = 0 if Fmainincome != 4
replace d_Fnoinc = 1 if Fmainincome == 4

label variable Fmainincome "1: Labor Income, 2: Entrepreneurial Income, 3: Capital Income, 4: No Income"
label variable Mmainincome "1: Labor Income, 2: Entrepreneurial Income, 3: Capital Income, 4: No Income"


********************************************************************************************************************
*** h. Main income type in the pre-birth year



********************************************************************************************************************
*** 1. Employment dummies (before: 03_child_penalties.do, section 0)
********************************************************************************************************************

*** Woman works: positive income; missing if woman not observed in this year
cap drop d_FWorks d_MWorks
gen d_FWorks = 1
replace d_FWorks = 0 if Finc == 0
replace d_FWorks = 0 if Finc == .
replace d_FWorks = . if FinData == 0

*** Man works: positive income; missing if man not observed in this year
gen d_MWorks = 1
replace d_MWorks = 0 if Minc == 0
replace d_MWorks = 0 if Minc == .
replace d_MWorks = . if MinData == 0


********************************************************************************************************************
*** 2. Main income in the pre-birth year (sample splits)
********************************************************************************************************************

*** Woman (same definition as in 02_sample_restrictions.do; recreated here so that the existing
*** regression sample carries the current definition)
cap drop DPreLaborInc DPreEntrInc

*** Woman

// Main income entrepreneurial
gen DPreEntrInc = 0
replace DPreEntrInc = 1 if Fmainincome == 2
replace DPreEntrInc = 0 if Jahr < (by_child1 - 1)
replace DPreEntrInc = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreEntrInc = max(DPreEntrInc)

// Main income labor
gen DPreLaborInc = 0
replace DPreLaborInc = 1 if Fmainincome == 1
replace DPreLaborInc = 0 if Jahr < (by_child1 - 1)
replace DPreLaborInc = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreLaborInc = max(DPreLaborInc)

// Main income capital income
gen DPreCapInc = 0
replace DPreCapInc = 1 if Fmainincome == 3
replace DPreCapInc = 0 if Jahr < (by_child1 - 1)
replace DPreCapInc = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreCapInc = max(DPreCapInc)

// Main income no income
gen DPreNoInc = 0
replace DPreNoInc = 1 if Fmainincome == 4
replace DPreNoInc = 0 if Jahr < (by_child1 - 1)
replace DPreNoInc = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreNoInc = max(DPreNoInc)

// Main income self-employed
gen DPreSEInc = 0
replace DPreSEInc = 1 if Fmainincome == 2 & d_Fmainselfemp == 1
replace DPreSEInc = 0 if Jahr < (by_child1 - 1)
replace DPreSEInc = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreSEInc = max(DPreSEInc)

// Main income business
gen DPreBusiInc = 0
replace DPreBusiInc = 1 if Fmainincome == 2 & d_Fmainbusi == 1
replace DPreBusiInc = 0 if Jahr < (by_child1 - 1)
replace DPreBusiInc = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreBusiInc = max(DPreBusiInc)



*** Man 
// Main income entrepreneurial
gen DPreEntrInc_M = 0
replace DPreEntrInc_M = 1 if Mmainincome == 2
replace DPreEntrInc_M = 0 if Jahr < (by_child1 - 1)
replace DPreEntrInc_M = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreEntrInc_M = max(DPreEntrInc_M)

// Main income labor
gen DPreLaborInc_M = 0
replace DPreLaborInc_M = 1 if Mmainincome == 1
replace DPreLaborInc_M = 0 if Jahr < (by_child1 - 1)
replace DPreLaborInc_M = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreLaborInc_M = max(DPreLaborInc_M)

// Main income capital income
gen DPreCapInc_M = 0
replace DPreCapInc_M = 1 if Mmainincome == 3
replace DPreCapInc_M = 0 if Jahr < (by_child1 - 1)
replace DPreCapInc_M = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreCapInc_M = max(DPreCapInc_M)

// Main income no income
gen DPreNoInc_M = 0
replace DPreNoInc_M = 1 if Mmainincome == 4
replace DPreNoInc_M = 0 if Jahr < (by_child1 - 1)
replace DPreNoInc_M = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreNoInc_M = max(DPreNoInc_M)

// Main income self-employed
gen DPreSEInc_M = 0
replace DPreSEInc_M = 1 if Mmainincome == 2 & d_Mmainselfemp == 1
replace DPreSEInc_M = 0 if Jahr < (by_child1 - 1)
replace DPreSEInc_M = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreSEInc_M = max(DPreSEInc_M)

// Main income business
gen DPreBusiInc_M = 0
replace DPreBusiInc_M = 1 if Mmainincome == 2 & d_Mmainbusi == 1
replace DPreBusiInc_M = 0 if Jahr < (by_child1 - 1)
replace DPreBusiInc_M = 0 if Jahr > (by_child1 - 1)
bys Steuerfnr: ereplace DPreBusiInc_M = max(DPreBusiInc_M)


*** Copy of the "all mothers" indicator, so that male loops can always use the suffix _M
cap drop DSampleAll_M
gen DSampleAll_M = DSampleAll


********************************************************************************************************************
*** 3. Marital status in t-2/t-1 (event_time == 8/9)
********************************************************************************************************************

* Married in t-2 (already)
gen DMarried_pre2 = (married == 1 & event_time == 8)
bys Steuerfnr: ereplace DMarried_pre2 = max(DMarried_pre2)

* Single in t-2 (already)
gen DSingle_pre2 = (married == 0 & event_time == 8)
bys Steuerfnr: ereplace DSingle_pre2 = max(DSingle_pre2)

* Married in t-1 (already)
gen DMarried_pre1 = (married == 1 & event_time == 9)
bys Steuerfnr: ereplace DMarried_pre1 = max(DMarried_pre1)

* Single in t-1 (already)
gen DSingle_pre1 = (married == 0 & event_time == 9)
bys Steuerfnr: ereplace DSingle_pre1 = max(DSingle_pre1)

********************************************************************************************************************
*** 4. Self-employment and earnings of the spouses in t-2 and t-1
********************************************************************************************************************

*** Man earns more than woman in t-2 and t-1
cap drop DMearnsmore
gen DMearnsmore = 0
replace DMearnsmore = 1 if ((Minc > Finc) & event_time == 8)
replace DMearnsmore = 1 if ((Minc > Finc) & event_time == 9)
replace DMearnsmore = 0 if ((Minc <= Finc) & event_time == 8)
replace DMearnsmore = 0 if ((Minc <= Finc) & event_time == 9)

replace DMearnsmore = -100 if ((Minc == .) & event_time == 8) | ((Finc == .) & event_time == 8)
replace DMearnsmore = -100 if ((Minc == .) & event_time == 9) | ((Finc == .) & event_time == 9)
replace DMearnsmore = -100 if (MinData == 0 & event_time == 8) | (MinData == 0 & event_time == 9)

bys Steuerfnr: ereplace DMearnsmore = total(DMearnsmore)
replace DMearnsmore = . if DMearnsmore < 0
replace DMearnsmore = 0 if DMearnsmore == 1
replace DMearnsmore = 1 if DMearnsmore == 2


*** Save full data set
cap drop __*
compress

********************************************************************************************************************
*** B. Build the regression samples (balanced panels)
***    p5: observed in all 8 years t-2 to t+5 -> reg_sample_balanced_ags.dta    (event studies 03-06, rollout p5)
***    p4: observed in all 7 years t-2 to t+4 -> reg_sample_balanced_p4_ags.dta (rollout p4, keeps births 2014)
***    In both panels a mother is kept in ALL her years once she is observed in every year of the window.
********************************************************************************************************************

	keep if MinData == 1 | FinData == 1 // one person must be in data

	* number of observed years in t-2 to t+5 (p5 window) and in t-2 to t+4 (p4 window)
	bysort Steuerfnr: egen n_win5 = total(inrange(event_time, -2, 5))
	bysort Steuerfnr: egen n_win4 = total(inrange(event_time, -2, 4))
	tab n_win5
	tab n_win4

	* Redefine event_time (shift by 10 again; birth is at event = 10)
	replace event_time = event_time + 10 // no negative factors allowed; birth is at event = 10
	char event_time[omit] 9 // omit prebirth year
	cap drop __*
	xi i.event_time

*** p4 panel: balanced t-2 to t+4 (must be all 7 years)
	preserve
		keep if n_win4 == 7
		drop n_win4 n_win5
		save "$arbeitsdatenpfad/reg_sample_balanced_p4_ags.dta", replace
	restore

*** p5 panel: balanced t-2 to t+5 (must be all 8 years)
	keep if n_win5 == 8
	drop n_win4 n_win5
	save "$arbeitsdatenpfad/reg_sample_balanced_ags.dta", replace

exit
