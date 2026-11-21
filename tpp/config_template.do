********************************************************************************************************************
*** Child Penalties (TPP): local configuration TEMPLATE
********************************************************************************************************************
*** Copy this file to "config.do" in the same folder and fill in the paths of your environment.
*** config.do is listed in .gitignore and is never committed, so paths and file names of the
*** data centre stay out of the repository.
***
*** All do-files only use the globals defined here; no do-file contains a hard-coded path.
********************************************************************************************************************

*** Name of the run (used for the output folder, e.g. the date of the run)
global datum            "YYYYMMDD"

*** Folder with the original TPP extract (read ONLY in 01_prepare_tpp_2018_Vollerhebung.do)
global vollmaterial     "<path to the folder with the original TPP extract>"

*** File name of the original TPP extract in $vollmaterial
global dateiname        "<file name of the TPP extract>.dta"

*** Folder with the do-files of this repository (the folder that contains 00_master.do)
global dofilepfad       "<path to>/tpp"

*** Folder for all intermediate data sets (all do-files load and save here)
global arbeitsdatenpfad "<path to the working-data folder>"

*** Folder with the external regional data (kreis_2020.csv, gemeindecharakteristika.csv),
*** created by regional_data/02_build_regional_data.R
global extpfad          "<path to the folder with the external regional csv files>"

*** Output folder of this run (results for release, log file)
global outputpfad       "<path to the output folder>/output_$datum"

*** Optional: folder with user-written ado files (leave empty if not needed)
global adopath          ""
