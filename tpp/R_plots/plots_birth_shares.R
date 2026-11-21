############################################################################
# plots_birth_shares.R
#
# Share of first births by main income type in the pre-birth year
# (employed, liberal professionals, business owners; together 100%),
# by year of birth, as stacked area chart, separately by gender:
#   birth_shares_females.pdf, birth_shares_males.pdf
#
# Data: birthcount.xlsx from 04b_descriptives_birthcount_income.do
#   sheet income_type_female: Jahr, Fmainincome_prebirth, birth_count
#   sheet income_type_male:   Jahr, Mmainincome_prebirth, birth_count
# Capital income and no income are dropped. Share = births of a type /
# births of the three types in that year.
#
# Packages: ggplot2, ggpattern, readxl (loaded and installed if needed via pacman)
############################################################################

# Load packages via pacman (installs them if missing)
if (!require("pacman")) install.packages("pacman")
pacman::p_load(ggplot2,      # plots
               ggpattern,    # stripes and dots in the areas
               readxl)       # read birthcount.xlsx

# --------------------------------------------------------------------------
# Settings: groups, labels, colours
# --------------------------------------------------------------------------
# Codes of the three groups and their labels.
# Change the labels here, e.g. "Employed", "Independent professionals", "Business"
groups <- c("1", "21", "22")
labels <- c("1"  = "Employed",
            "21" = "Liberal Professionals",
            "22" = "Business Owners")

# Main colour per gender
col_female <- "#E6750A"   # main female colour (orange)
col_male   <- "#2166AC"   # main male colour (blue)

# Three versions of each main colour, one per type (same order as groups).
# Default: darker, main and lighter shade. Overwrite with own colours if wanted,
# e.g. shades_female <- c("1" = "#B35A00", "21" = "#E6750A", "22" = "#F2A65A")
shade <- function(col) {
  c(colorRampPalette(c(col, "black"))(10)[3],   # slightly darker
    col,                                        # main colour
    colorRampPalette(c(col, "white"))(10)[4])   # slightly lighter
}
shades_female <- setNames(shade(col_female), groups)
shades_male   <- setNames(shade(col_male),   groups)

# --------------------------------------------------------------------------
# Paths
# --------------------------------------------------------------------------
source("config.R")   # sets results_dir and plots_dir (copy config_template.R to config.R)
outputpfad <- file.path(plots_dir, "plots_birth_shares")
dir.create(outputpfad, showWarnings = FALSE, recursive = TRUE)

# Common look of all plots
my_theme <- theme_bw(base_size = 14) +
  theme(panel.grid.minor   = element_blank(),
        panel.grid.major.x = element_blank(),
        panel.border       = element_blank(),
        axis.line          = element_line(colour = "black"),
        strip.background   = element_blank(),        # panel titles without a box
        strip.text         = element_text(size = 11),
        plot.title         = element_text(hjust = 0.5),
        legend.position    = "bottom")

# ==========================================================================
# Plot
# ==========================================================================
# Settings
# birthcount.xlsx from 04b_descriptives_birthcount_income.do (first folder in results_dir that has it)
birthcount_file <- file.path(results_dir, "birthcount.xlsx")
birthcount_file <- birthcount_file[file.exists(birthcount_file)][1]

# Order of the areas from the BOTTOM up (and of the legend): same groups as above
types_area <- groups                                  # "1", "21", "22"

# Pattern per type: none for employed, stripes for liberal professionals,
# dots for business owners
patterns_area <- c("1" = "none", "21" = "stripe", "22" = "circle")

# Look of the stripes and dots
pattern_density_area <- 0.25     # size of stripes / dots (share of spacing)
pattern_spacing_area <- 0.02     # distance between stripes / dots

for (sx in c("Female", "Male")) {

  # Read the counts of this gender
  sheet <- ifelse(sx == "Female", "income_type_female", "income_type_male")
  bc    <- read_excel(birthcount_file, sheet = sheet)
  names(bc) <- c("year", "type", "births")          # Jahr, F/Mmainincome_prebirth, birth_count
  bc$type <- as.character(bc$type)
  bc <- bc[bc$type %in% types_area, ]               # keep employed, liberal professionals, business owners

  # Share of births of each type in each year (the three types add up to 100%)
  bc$share <- bc$births / ave(bc$births, bc$year, FUN = sum)

  # Labels in the order of types_area (first level = bottom area)
  bc$label <- factor(labels[bc$type], levels = labels[types_area])
  # The areas are stacked with the LAST group at the bottom -> reverse the order
  bc$stack <- factor(bc$label, levels = rev(levels(bc$label)))

  # Colours: shades of the gender colour
  shades  <- if (sx == "Female") shades_female else shades_male
  cols    <- setNames(shades[types_area], labels[types_area])
  pats    <- setNames(patterns_area[types_area], labels[types_area])
  pat_col <- shades[["1"]]                          # stripes and dots in the darkest shade

  p <- ggplot(bc, aes(x = year, y = share, fill = label, pattern = label, group = stack)) +
    geom_area_pattern(position        = "stack",
                      colour          = "white",    # thin white lines between the areas
                      linewidth       = 0.3,
                      pattern_colour  = pat_col,
                      pattern_fill    = pat_col,
                      pattern_density = pattern_density_area,
                      pattern_spacing = pattern_spacing_area,
                      pattern_angle   = 45) +
    # Same name and breaks for fill and pattern -> one legend with colour and pattern
    scale_fill_manual(values = cols, breaks = labels[types_area]) +
    scale_pattern_manual(values = pats, breaks = labels[types_area]) +
    scale_x_continuous(breaks = sort(unique(bc$year)), expand = c(0, 0)) +
    scale_y_continuous(labels = function(x) paste0(100 * x, "%"),
                       breaks = seq(0, 1, 0.2), expand = c(0, 0)) +
    labs(x = "Year of first birth", y = "Share of first births", fill = NULL, pattern = NULL) +
    my_theme +
    theme(legend.key.size = unit(0.6, "cm"))        # larger keys so the patterns are visible

  file <- ifelse(sx == "Female", "birth_shares_females.pdf", "birth_shares_males.pdf")
  ggsave(file.path(outputpfad, file), p, width = 9, height = 5)
}
