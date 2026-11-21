********************************************************************************************************************
*** Child Penalties: Plots of the childcare event studies (results of 08_cc_kleven.do)
********************************************************************************************************************
*** Project title:     <Die Auswirkungen deutscher Steuer-, Gebuehren- und Sozialversicherungssysteme
***                     auf das Verhalten der Steuerzahler>
*** Data:              Results (Excel) of 08_cc_kleven.do, no microdata
*** Do-file:           08b_cc_kleven_plots.do
*** Created:           02 December 2026
*** Last updated:      02 December 2026
*** Author:            Amelie Grosenick
*** Log file:          child_penalties.log (opened in 00_master.do), or none if run alone
***
*** PURPOSE
***   Basic plots to look at the results of 08_cc_kleven.do. For each sample and outcome, four figures
***   (as in Kleven et al. 2024, Fig. 9 / 10):
***   a) Outcome before birth (e = -1) around the expansion: change relative to t = -1, treated vs. control
***   b) Impact on the child penalty by year from the expansion, averaged over e = 0 to 5, treated vs. control,
***      with the TOT in the note
***   c) Change of the child penalty by year after birth (penalty_change, averaged over the t-window of 08)
***   d) Child penalty by year after birth: control vs. treated Kreise
***   Samples / outcomes for which no Excel sheet exists are skipped.
***
*** STRUCTURE
***   Settings (paths, samples, outcomes)
***   1) Figures a and b (first sheet <outcome>: all e x t cells)
***   2) Figures c and d (second sheet <outcome>_pen: child penalties per year after birth)
***
*** INPUT DATA
***   $outputpfad/cc_kleven_<sample>.xlsx, sheets <outcome> and <outcome>_pen (from 08_cc_kleven.do)
***
*** OUTPUT
***   $cc_plotpfad/cc_<sample>_<outcome>_a_prebirth.pdf
***   $cc_plotpfad/cc_<sample>_<outcome>_b_impact_t.pdf
***   $cc_plotpfad/cc_<sample>_<outcome>_c_change_e.pdf
***   $cc_plotpfad/cc_<sample>_<outcome>_d_penalty_e.pdf
***
*** OUTPUT FOR RELEASE
***   NO. Plots of results that are already released (Excel files of 08_cc_kleven.do).
***
*** SIGNS (important for reading the figures)
***   - Figures a and b use Kleven's sign (scaled effects): in b, > 0 = SMALLER child penalty in treated Kreise.
***   - Figures c and d use positive penalties: in c, > 0 = LARGER child penalty in treated Kreise.
***
*** VARIABLES USED (columns of the Excel files from 08_cc_kleven.do)
***   group                  0 change control, 1 change treated, 2 penalty level control, 5 diff-in-diff
***   e, t                   Years relative to the first birth / to the expansion
***   b, se, lb, ub          Scaled coefficient, standard error, 95% CI
***   tot, tot_se            TOT (effect of moving coverage from 0 to 100%)
***   penalty_control(_lb/_ub), penalty_treated(_lb/_ub), penalty_change(_lb/_ub)   sheet <outcome>_pen
***
*** VARIABLES GENERATED IN THIS FILE (not saved)
***   se2, se_avg            Squared / averaged standard error (average over e = 0 to 5, as Kleven)
********************************************************************************************************************


********************************************************************************************************************
*** Settings
********************************************************************************************************************

*** Folder of the Excel results: $outputpfad from config.do. To run this file alone (e.g. on the released
*** results on your own computer), set the global outputpfad to the folder with the cc_kleven_*.xlsx files first.
if "$outputpfad" == "" {
	di as error "Set the global outputpfad (folder with the cc_kleven_*.xlsx files) before running this file."
	exit 198
}

*** Folder for the figures
global cc_plotpfad "$outputpfad/plots_childcare"
cap mkdir "$cc_plotpfad"

*** Samples and outcomes to plot (same names as in 08_cc_kleven.do)
global cc_samples  DSampleAll DPreLaborInc DPreEntrInc
global cc_outcomes Finc d_FWorks

*** Colours as in Kleven: treated red, control blue
local cl_t "cranberry"
local cl_c "navy"


********************************************************************************************************************
*** 1. Figures a and b: all e x t cells (sheet <outcome>)
********************************************************************************************************************

foreach s of global cc_samples {
	foreach y of global cc_outcomes {

		*** Load the results; skip if the file or sheet does not exist
		capture import excel using "$outputpfad/cc_kleven_`s'.xlsx", sheet("`y'") firstrow clear
		if _rc != 0 {
			di "No results for `y' in sample `s': skipped"
			continue
		}

		*** export excel writes the value labels of group as text: convert back to the numbers
		capture confirm string variable group
		if _rc == 0 {
			gen g = .
			replace g = 0 if group == "change control"
			replace g = 1 if group == "change treated"
			replace g = 2 if group == "penalty level control"
			replace g = 5 if group == "diff-in-diff"
			drop group
			rename g group
		}

		*** TOT for the note of figure b
		local tot    : di %5.3f tot[1]
		local tot_se : di %5.3f tot_se[1]

		*** a) Outcome in the year before birth (e = -1), relative to t = -1
		twoway (rarea lb ub t if group == 0 & e == -1, sort color(`cl_c'%30) lwidth(none)) ///
			(rarea lb ub t if group == 1 & e == -1, sort color(`cl_t'%30) lwidth(none)) ///
			(connected b t if group == 0 & e == -1, sort color(`cl_c')) ///
			(connected b t if group == 1 & e == -1, sort color(`cl_t')), ///
			xline(-0.5, lcolor(red)) yline(0, lcolor(gs10)) xlabel(-5(1)10) ///
			xtitle("Years from Childcare Expansion") ytitle("Change in Outcome Before Birth (e = -1)") ///
			legend(order(4 "Treated Kreise" 3 "Control Kreise")) ///
			title("`y', `s'", size(medium)) graphregion(color(white))
		graph export "$cc_plotpfad/cc_`s'_`y'_a_prebirth.pdf", replace

		*** b) Impact on the child penalty by year from the expansion, averaged over e = 0 to 5
		* Average as in Kleven: mean of the coefficients, se = sqrt(mean of the squared se)
		preserve
			keep if inlist(group, 0, 1) & inrange(e, 0, 5)
			gen se2 = se^2
			collapse (mean) b se2, by(group t)
			gen se_avg = sqrt(se2)
			gen lb = b - 1.96*se_avg			// collapse dropped the old lb / ub
			gen ub = b + 1.96*se_avg

			twoway (rarea lb ub t if group == 0, sort color(`cl_c'%30) lwidth(none)) ///
				(rarea lb ub t if group == 1, sort color(`cl_t'%30) lwidth(none)) ///
				(connected b t if group == 0, sort color(`cl_c')) ///
				(connected b t if group == 1, sort color(`cl_t')), ///
				xline(-0.5, lcolor(red)) yline(0, lcolor(gs10)) xlabel(-5(1)10) ///
				xtitle("Years from Childcare Expansion") ///
				ytitle("Impact on Child Penalty, e = 0 to 5" "(> 0 = smaller penalty)") ///
				legend(order(4 "Treated Kreise" 3 "Control Kreise")) ///
				note("TOT (coverage from 0 to 100%): `tot' (`tot_se')") ///
				title("`y', `s'", size(medium)) graphregion(color(white))
			graph export "$cc_plotpfad/cc_`s'_`y'_b_impact_t.pdf", replace
		restore
	}
}


********************************************************************************************************************
*** 2. Figures c and d: child penalties per year after birth (sheet <outcome>_pen)
********************************************************************************************************************

foreach s of global cc_samples {
	foreach y of global cc_outcomes {

		*** Load the results; skip if the file or sheet does not exist
		capture import excel using "$outputpfad/cc_kleven_`s'.xlsx", sheet("`y'_pen") firstrow clear
		if _rc != 0 {
			di "No penalty sheet for `y' in sample `s': skipped"
			continue
		}

		*** c) Change of the child penalty caused by the expansion (> 0 = larger penalty)
		twoway (rarea penalty_change_lb penalty_change_ub e, sort color(`cl_c'%30) lwidth(none)) ///
			(connected penalty_change e, sort color(`cl_c')), ///
			xline(-0.5, lcolor(red)) yline(0, lcolor(gs10)) xlabel(-5(1)10) ///
			xtitle("Years from Birth of First Child") ///
			ytitle("Change in Child Penalty" "(> 0 = larger penalty)") ///
			legend(off) title("`y', `s'", size(medium)) graphregion(color(white))
		graph export "$cc_plotpfad/cc_`s'_`y'_c_change_e.pdf", replace

		*** d) Child penalty in control and treated Kreise
		twoway (rarea penalty_control_lb penalty_control_ub e, sort color(`cl_c'%30) lwidth(none)) ///
			(rarea penalty_treated_lb penalty_treated_ub e, sort color(`cl_t'%30) lwidth(none)) ///
			(connected penalty_control e, sort color(`cl_c')) ///
			(connected penalty_treated e, sort color(`cl_t')), ///
			xline(-0.5, lcolor(red)) yline(0, lcolor(gs10)) xlabel(-5(1)10) ///
			xtitle("Years from Birth of First Child") ytitle("Child Penalty (share of counterfactual)") ///
			legend(order(4 "Treated Kreise" 3 "Control Kreise")) ///
			title("`y', `s'", size(medium)) graphregion(color(white))
		graph export "$cc_plotpfad/cc_`s'_`y'_d_penalty_e.pdf", replace
	}
}

exit
