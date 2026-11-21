# ==============================================================================
# Child Penalties (TPP): configuration of the R plot scripts - TEMPLATE
# ------------------------------------------------------------------------------
# Copy this file to config.R (same folder) and fill in the two folders.
# config.R is in .gitignore and is never committed.
# Run the plot scripts with this folder (tpp/R_plots) as working directory.
# ==============================================================================

# Folder(s) with the RELEASED Excel results of the Stata pipeline ($outputpfad of a run).
# More than one folder is possible, e.g. c(".../output_A", ".../output_B"); the scripts take
# each file from the first folder that has it.
results_dir <- c("<path to the released results>")

# Folder for the figures (sub-folders are created by the scripts)
plots_dir <- "<path to the folder for the figures>"
