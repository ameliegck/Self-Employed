*==============================================================================
* Child Penalties: regional data - configuration TEMPLATE (for 03_regional_crosswalk.do)
*------------------------------------------------------------------------------
* Copy this file to config.do (same folder) and fill in the folders (same as in config.R).
* config.do is in .gitignore and is never committed.
*==============================================================================

* Main data folder (contains Regionaldaten/BBSR)
global data_dir  "<path to the data folder>"

* Folder for the cleaned regional data
global clean_dir "$data_dir/regional_data_cleaned"
