********************************************************************************
*** Mikrozensus 2018: Master file
********************************************************************************
*** Data:          Mikrozensus 2018, Remote SUF
*** Do-file:       0_master.do
*** Created:       11 December 2026
*** Last updated:  11 December 2026
*** Author:        Amelie Grosenick
*** Log file:      $exp/${outputname}.log (opened here)
***
*** PURPOSE
***   Sets the paths, opens the log file and calls all Mikrozensus do-files.
***   Choose which do-files are run with the switches below.
***
*** STRUCTURE
***   0a_programs.do                     helper programs for the Excel export
***   1_prep.do                          data preparation, all variables
***   2_descriptives_selfemployed.do     descriptives of the self-employed
***   3_childcare_selfemployed.do        childcare (ad hoc module 2018)
***   4_children_timing_selfemployed.do  start of SE, timing to first child, fertility
***   5_reweighting_selfemployed.do      reweighting SE to EMPL as in the tax data, balance table
***
*** OUTPUT FOR RELEASE
***   Log file and all files $exp/mz_*.xlsx (see headers of 2_ and 3_).
***   Every table has unweighted observation numbers (N) for the check.
********************************************************************************

clear all
set more off

* SET PATHS: all paths are set in config.do (copy config_template.do to config.do; not in the repository).
* Run this file with the mikrozensus folder as working directory.
capture confirm file "config.do"
if _rc {
	di as error "config.do not found. Copy config_template.do to config.do and fill in the paths."
	exit 601
}
do "config.do"

global outputname "mz_selfemployed_log"

* SWITCHES (1 = run, 0 = skip)
global PREP 1        // 1_prep.do (must have run once before 2_ and 3_)
global DESC 1        // 2_descriptives_selfemployed.do
global CHILDCARE 1   // 3_childcare_selfemployed.do
global TIMING 1      // 4_children_timing_selfemployed.do
global REWEIGHT 1    // 5_reweighting_selfemployed.do

* start log
capture log close
log using "$exp/${outputname}.log", replace

* run files
do "$wdir/0a_programs.do"
if $PREP == 1 do "$wdir/1_prep.do"
if $DESC == 1 do "$wdir/2_descriptives_selfemployed.do"
if $CHILDCARE == 1 do "$wdir/3_childcare_selfemployed.do"
if $TIMING == 1 do "$wdir/4_children_timing_selfemployed.do"
if $REWEIGHT == 1 do "$wdir/5_reweighting_selfemployed.do"

* close log
log close

exit
