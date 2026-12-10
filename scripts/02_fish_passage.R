################################################################################
# 02. Arctic grayling passage simulation summaries
#
# Reproduces: Figure 5, tributary pond densities and percent burned (Results),
# Table 3, and the tributary habitat losses at 20% passage (Results).
#
# Inputs: data/passage_habitat_by_huc12.csv  (passage simulation output)
#         data/tributary_valley_bottoms.csv  (valley bottoms by tributary, ponds, fire)
# Output: output/tables/ and output/figures/
#
################################################################################

library(dplyr)      # data organization
library(ggplot2)    # plotting
library(cowplot)    # plot theme
library(patchwork)  # Figure 5 panels

tab_dir <- "output/tables"
fig_dir <- "output/figures"
dir.create(tab_dir, showWarnings = FALSE, recursive = TRUE)
dir.create(fig_dir, showWarnings = FALSE, recursive = TRUE)


# Passage simulation output ----------------------------------------------------

# Habitat length (m) reachable in each tributary (HUC12) at each passage rate
pop <- read.csv("data/passage_habitat_by_huc12.csv", colClasses = c(HUC12 = "character"))
# Percent of habitat still reachable vs no dams (100% passage)
total_len <- pop %>% filter(POP_rate == 100) %>% select(HUC12, total_100 = total_length_m)
pop <- pop %>%
  left_join(total_len, by = "HUC12") %>%
  mutate(percent_available_habitat = pass_length_m / total_100 * 100)


# Pond density and percent burned by tributary ---------------------------------

trib <- read.csv("data/tributary_valley_bottoms.csv", colClasses = c(HUC12 = "character"))
# Valley bottoms stored as several pieces (same uRCA) are combined: piece areas and pond
# counts are summed; fire attributes (repeated on each piece) are counted once.
# Burned area = MTBS low + moderate + high severity, capped at the valley bottom's area,
# fires that ignited in or before 2017 (the imagery year) only.
trib <- trib %>%
  filter(!is.na(HUC12)) %>%
  mutate(fire_year    = as.integer(substr(Fire_Event_Ignition_Date, 1, 4)),
         burn_km2_raw = coalesce(BS2_AreaKm2, 0) + coalesce(BS3_AreaKm2, 0) + coalesce(BS4_AreaKm2, 0)) %>%
  group_by(HUC12, uRCA) %>%
  summarize(VB_Area_SqKm = sum(RCA_Area_SqKm, na.rm = TRUE),
            Point_Count  = sum(Point_Count, na.rm = TRUE),
            fire_year    = first(fire_year),
            burn_km2_raw = first(burn_km2_raw),
            .groups = "drop") %>%
  mutate(burned_km2 = ifelse(!is.na(fire_year) & fire_year <= 2017,
                             pmin(burn_km2_raw, VB_Area_SqKm), 0))

# Per tributary: ponds per km2 of valley bottom, and percent of valley-bottom area burned
huc <- trib %>%
  group_by(HUC12) %>%
  summarize(VB_Area_SqKm = sum(VB_Area_SqKm, na.rm = TRUE),
            Beaver_Count = sum(Point_Count, na.rm = TRUE),
            Burned_km2   = sum(burned_km2, na.rm = TRUE),
            .groups = "drop") %>%
  mutate(Beaver_Density = Beaver_Count / VB_Area_SqKm,
         Percent_Burned = 100 * Burned_km2 / VB_Area_SqKm)
write.csv(huc, file.path(tab_dir, "tributary_density_and_burn.csv"), row.names = FALSE)

# Tributaries with ponds (133)
dat5 <- pop %>%
  left_join(huc, by = "HUC12") %>%
  filter(Beaver_Density > 0)
dat5$POP_rate <- factor(dat5$POP_rate, levels = c(100, 80, 50, 20))

# Density summary overall and by basin (Results)
s100 <- dat5 %>% filter(POP_rate == "100")
dens_summary <- s100 %>%
  summarize(n_tributaries = n(), min = min(Beaver_Density), max = max(Beaver_Density),
            mean = mean(Beaver_Density), sd = sd(Beaver_Density))
basin_summary <- s100 %>% group_by(basin) %>%
  summarize(n_tributaries = n(), mean_density = mean(Beaver_Density),
            n_burned = sum(Percent_Burned > 0), mean_pct_burned = mean(Percent_Burned), .groups = "drop")
write.csv(dens_summary, file.path(tab_dir, "tributary_density_summary.csv"), row.names = FALSE)
write.csv(basin_summary, file.path(tab_dir, "basin_density_summary.csv"), row.names = FALSE)

# Straight-line fit of available habitat vs density or % burned, per passage rate
trend_stats <- function(d, xvar) d %>% group_by(POP_rate) %>%
  group_modify(~ {
    m <- lm(as.formula(paste("percent_available_habitat ~", xvar)), data = .x); s <- summary(m)
    data.frame(n = nrow(.x), slope = coef(m)[2], p_value = coef(s)[2, 4], r2 = s$r.squared)
  }) %>% ungroup()
burned5 <- dat5 %>% filter(Percent_Burned > 0)    # panel (b): burned tributaries only
write.csv(trend_stats(dat5, "Beaver_Density"), file.path(tab_dir, "figure5a_trend_stats.csv"), row.names = FALSE)
write.csv(trend_stats(burned5, "Percent_Burned"), file.path(tab_dir, "figure5b_trend_stats.csv"), row.names = FALSE)


# Figure 5 ---------------------------------------------------------------------

pop_cols <- c("100" = "darkblue", "80" = "darkgreen", "50" = "#E69F00", "20" = "darkred")
y_scale <- list(scale_y_continuous(breaks = seq(0, 100, 10)), coord_cartesian(ylim = c(0, 100)))
p5a <- ggplot(dat5, aes(x = Beaver_Density, y = percent_available_habitat, col = POP_rate)) +
  geom_point(alpha = 0.6, size = 3) +
  geom_smooth(method = "lm", se = FALSE, lwd = 1.5) +
  scale_color_manual(values = pop_cols) + y_scale + theme_cowplot() +
  labs(title = "(a)", x = expression("Beaver-pond density (ponds/km"^2*")"),
       y = "Percent Available Habitat", col = "Probability of Passage (%)")
p5b <- ggplot(burned5, aes(x = Percent_Burned, y = percent_available_habitat, col = POP_rate)) +
  geom_point(alpha = 0.6, size = 3) +
  geom_smooth(method = "lm", se = FALSE, lwd = 1.5) +
  scale_color_manual(values = pop_cols) + y_scale + theme_cowplot() +
  labs(title = "(b)", x = "Percent Burned", y = "Percent Available Habitat",
       col = "Probability of Passage (%)")
fig5 <- (p5a + p5b) + plot_layout(guides = "collect") &
  theme(legend.position = "bottom", plot.title = element_text(size = 14, face = "bold"))
ggsave(file.path(fig_dir, "figure5.jpeg"), fig5, width = 10, height = 5, units = "in", dpi = 600, bg = "white")


# Table 3 and habitat loss -----------------------------------------------------

# Habitat lost in each tributary at 20% passage, relative to no dams (100% passage)
p100 <- pop[pop$POP_rate == 100, c("HUC12", "basin", "pass_length_m")]
p20  <- pop[pop$POP_rate == 20,  c("HUC12", "pass_length_m")]
trib_loss <- merge(p100, p20, by = "HUC12", suffixes = c("_100", "_20"))
trib_loss$lost_km  <- (trib_loss$pass_length_m_100 - trib_loss$pass_length_m_20) / 1000
trib_loss$pct_lost <- 100 * (1 - trib_loss$pass_length_m_20 / trib_loss$pass_length_m_100)
trib_loss <- trib_loss[order(-trib_loss$pct_lost), ]
write.csv(trib_loss, file.path(tab_dir, "tributary_habitat_loss_20pct_passage.csv"), row.names = FALSE)

# Table 3: available habitat (km) by basin and passage rate, and % change from 100% passage.
# The Total row is calculated from the summed lengths.
table3 <- pop %>% group_by(basin, POP_rate) %>% summarise(km = sum(pass_length_m) / 1000, .groups = "drop")
table3 <- bind_rows(table3, table3 %>% group_by(POP_rate) %>% summarise(km = sum(km)) %>% mutate(basin = "Total"))
table3 <- table3 %>% group_by(basin) %>% mutate(pct_change = 100 * (km / km[POP_rate == 100] - 1)) %>% ungroup()
write.csv(table3, file.path(tab_dir, "table3_available_habitat.csv"), row.names = FALSE)
