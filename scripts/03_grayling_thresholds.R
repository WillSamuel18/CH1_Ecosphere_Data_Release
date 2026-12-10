################################################################################
# 03. Arctic grayling habitat thresholds (Appendix S2)
#
# Reproduces: Appendix S2 Table S1 and Figure S1. The thresholds used in the passage
# simulation (mean annual flow > 0.06 m3/s, gradient < 4%) come from the stream reaches
# with grayling in the Alaska Freshwater Fish Inventory (Yukon and Kuskokwim basins).
#
# Input:  data/grayling_observations.csv
# Output: output/tables/ and output/figures/
#
################################################################################

library(ggplot2)  # plotting

tab_dir <- "output/tables"
fig_dir <- "output/figures"
dir.create(tab_dir, showWarnings = FALSE, recursive = TRUE)
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)

gr <- read.csv("data/grayling_observations.csv")
flow <- gr$MEANANNCMS_Brabets        # mean annual flow (m3/s)
grad <- gr$GRADIENT_MEAN * 100       # gradient (%), stored as a proportion

# Table S1
s2_stats <- function(x) c(Min = min(x), P05 = unname(quantile(x, 0.05)), P10 = unname(quantile(x, 0.10)),
                          Mean = mean(x), Median = median(x), P95 = unname(quantile(x, 0.95)), Max = max(x))
tableS1 <- rbind(`Mean annual flow (m3/s)` = s2_stats(flow), `Gradient (%)` = s2_stats(grad))
write.csv(round(tableS1, 4), file.path(tab_dir, "appendix_s2_table_s1.csv"))

# Figure S1: histograms with dashed lines at the thresholds
s2_theme <- theme_classic() + theme(text = element_text(size = 15), axis.text = element_text(color = "black"),
                                    plot.title = element_text(face = "bold"))
s1a <- ggplot(data.frame(flow), aes(x = flow)) +
  geom_histogram(bins = 25, color = "black", fill = "cornflowerblue") +
  geom_vline(xintercept = 0.06, linetype = "dashed") +
  scale_x_log10(breaks = c(0.01, 0.1, 1, 10, 100, 1000), labels = c("0.01", "0.1", "1", "10", "100", "1000")) +
  labs(title = "(a)", x = expression("Mean annual flow (m"^3*"/s, log scale)"), y = "Frequency") + s2_theme
s1b <- ggplot(data.frame(grad), aes(x = grad)) +
  geom_histogram(binwidth = 0.5, boundary = 0, color = "black", fill = "cornflowerblue") +
  geom_vline(xintercept = 4, linetype = "dashed") +
  labs(title = "(b)", x = "Gradient (%)", y = "Frequency") + s2_theme
ggsave(file.path(fig_dir, "appendix_s2_figure_s1a.jpeg"), s1a, width = 6, height = 4, units = "in", dpi = 500, bg = "white")
ggsave(file.path(fig_dir, "appendix_s2_figure_s1b.jpeg"), s1b, width = 6, height = 4, units = "in", dpi = 500, bg = "white")
