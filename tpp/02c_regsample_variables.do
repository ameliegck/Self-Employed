********************************************************************************************************************
*** Child Penalties: Regression sample for the child penalty event studies (reg_sample_balanced.dta)
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Taxpayer Panel (TPP) 2001-2018
*** Do-file:           02c_regsample_variables.do
*** Created:           11 November 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do)
***
*** PURPOSE
***   Builds reg_sample_balanced.dta, the data set of all child penalty event studies (03 to 06b), from the
***   balanced panel t-2 to t+5 of 02_sample_restrictions.do.
***   In 02 the yearly dummies d_Fmainbusi / d_Fmainselfemp (and the male versions) are always 0 (see the notes
***   in 02), so DPreSEInc / DPreBusiInc (and _M) are always 0. They are corrected here. 03a and 04 apply the
***   same correction in memory; applying it twice gives the same values.
***
*** INPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced_ags.dta   (from 02_sample_restrictions.do, balanced t-2 to t+5)
***
*** OUTPUT DATA
***   $arbeitsdatenpfad/reg_sample_balanced.dta       (used in 03 to 06b; 02d and 03b add variables to it)
***
*** OUTPUT FOR RELEASE
***   NO. Data preparation only.
***
*** VARIABLES USED (created in earlier do-files)
***   d_Fmainentr, d_Mmainentr, Fmainincome, Mmainincome, Finc_busi_adj, Finc_selfempl_adj, Minc_busi_adj,
***   Minc_selfempl_adj, FinData, MinData, Jahr, by_child1, Steuerfnr     (01 / 02)
***
*** VARIABLES CHANGED IN THIS FILE
***   d_Fmainbusi, d_Fmainselfemp, d_Mmainbusi, d_Mmainselfemp        yearly main income business / self-empl.
***   DPreSEInc, DPreBusiInc, DPreSEInc_M, DPreBusiInc_M              main income self-empl. / business in t-1
********************************************************************************************************************

*** Load the balanced panel t-2 to t+5
use "$arbeitsdatenpfad/reg_sample_balanced_ags.dta", clear

*** Correct the business / self-employment dummies (they are all 0 in 02)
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

*** Check that all corrected dummies exist before saving
confirm variable d_Fmainbusi d_Fmainselfemp d_Mmainbusi d_Mmainselfemp DPreSEInc DPreBusiInc DPreSEInc_M DPreBusiInc_M

*** Save the regression sample of the event studies
compress
save "$arbeitsdatenpfad/reg_sample_balanced.dta", replace

exit
