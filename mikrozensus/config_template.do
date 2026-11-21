********************************************************************************
*** Mikrozensus 2018: local configuration TEMPLATE
********************************************************************************
*** Copy this file to "config.do" (same folder) and fill in the paths.
*** config.do is in .gitignore and is never committed.
********************************************************************************

* Folder with the do-files of this repository (the mikrozensus folder)
global wdir       "<path to>/mikrozensus"

* Raw data: Mikrozensus 2018 (Remote SUF), full file name
global data_raw   "<path to the Mikrozensus 2018 file>.dta"

* Folder for the prepared data (mz2018_prep.dta)
global data_clean "<path to the folder for prepared data>"

* Folder for temporary helper files
global temp       "<path to the folder for temporary files>"

* Export folder (log file and Excel results for the release check)
global exp        "<path to the export folder>"
