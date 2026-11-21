# ==============================================================================
# Child Penalties: regional data - configuration TEMPLATE
# ------------------------------------------------------------------------------
# Copy this file to config.R (same folder) and fill in the folders.
# config.R is in .gitignore and is never committed.
# Run the R scripts with this folder (regional_data) as working directory.
# ==============================================================================

# Main data folder. Expected structure (public raw data, see README):
#   <data_dir>/Regionaldaten/BBSR/                 BBSR Umsteigeschluessel, Kreistypen
#   <data_dir>/Regionaldaten/Regionalstatistik/     GENESIS tables (<code>.xlsx), Kita 2006,
#                                                   hebesaetze_rohdaten/ (yearly Hebesatz files)
#   <data_dir>/Regionaldaten/vg250_2020/            BKG shapefiles (VG250_KRS, VG250_LAN)
#   <data_dir>/Regionaldaten/variablenliste.xlsx    which variables to keep
data_dir  <- "<path to the data folder>"

# Folder for the cleaned regional data (gemeindecharakteristika.csv, kreis_2020.csv, ...).
# This folder is $extpfad in tpp/config.do.
clean_dir <- file.path(data_dir, "regional_data_cleaned")

# Folder for the figures of 04_check_cc_coverage.R
fig_dir   <- "<path to the folder for the figures>"
