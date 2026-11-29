# National-scale test of the funding-vs-vulnerability claim behind the
# criteria matrix, extending the 6-state figure to every state/territory in
# the aggregated data, and controlling for disaster frequency (the main gap
# flagged in the policy analysis's "what this cannot answer" section).
suppressPackageStartupMessages({
  library(readr); library(dplyr); library(ggplot2); library(ggrepel); library(broom)
})

base <- "/Users/natalieesquivel/Downloads/AppliedAIProject/disaster_equity_data"
setwd(base)
dir.create("national_analysis", showWarnings = FALSE)

six_states <- c("Louisiana", "Kentucky", "Mississippi", "Oklahoma", "West Virginia", "Arkansas", "Alabama", "New Mexico")

fund <- read_csv("aggregated/openfema_funding_by_state_2017_2026.csv", show_col_types = FALSE)
cejst <- read_csv("aggregated/cejst_by_state.csv", show_col_types = FALSE)
nri <- read_csv("aggregated/nri_by_state.csv", show_col_types = FALSE) %>% select(state, eal_score)

territories <- c("Puerto Rico", "Guam", "Virgin Islands", "American Samoa", "Northern Mariana Islands")

combined_all <- inner_join(fund, cejst, by = "state") %>%
  inner_join(nri, by = "state") %>%
  filter(population > 0, total_federal_funding >= 0) %>%
  mutate(
    funding_per_capita = total_federal_funding / population,
    log_funding_per_capita = log(funding_per_capita + 1),
    in_six_state_set = state %in% six_states,
    is_territory = state %in% territories
  )

# Territories are excluded from the primary analysis: their tiny populations
# turn modest absolute dollar amounts into extreme per-capita figures (e.g.
# American Samoa and the Virgin Islands rank #1-2 nationally on per-capita
# funding purely from this denominator effect), which distorts a pooled
# regression rather than reflecting the targeting mechanism the policy
# analysis is actually about. They're reported separately below.
combined <- combined_all %>% filter(!is_territory)

cat("States+DC in primary analysis:", nrow(combined), " | Territories (reported separately):", sum(combined_all$is_territory), "\n\n")
write_csv(combined_all, "national_analysis/national_funding_vulnerability_table.csv")

# ---- 1. Correlation, 50 states + DC (primary) ----

cor_raw <- cor(combined$pct_population_disadvantaged, combined$funding_per_capita, method = "pearson")
cor_log <- cor(combined$pct_population_disadvantaged, combined$log_funding_per_capita, method = "pearson")
cor_spearman <- cor(combined$pct_population_disadvantaged, combined$funding_per_capita, method = "spearman")

# For comparison only: same correlation with territories pooled back in
cor_log_with_territories <- cor(combined_all$pct_population_disadvantaged, combined_all$log_funding_per_capita, method = "pearson")

# ---- 2. Regression controlling for disaster frequency ----

model_uncontrolled <- lm(log_funding_per_capita ~ pct_population_disadvantaged, data = combined)
model_controlled <- lm(log_funding_per_capita ~ pct_population_disadvantaged + pa_disasters, data = combined)
# Severity-weighted alternative: FEMA's National Risk Index Expected Annual
# Loss score (EAL_SCORE) in place of a raw disaster count -- see
# data/nri/README.md for why this is a cleaner control (it's a pre-existing,
# FEMA-modeled hazard-exposure measure, not something mechanically close to
# the funding outcome itself the way a declared-disaster count is).
model_severity <- lm(log_funding_per_capita ~ pct_population_disadvantaged + eal_score, data = combined)
model_both <- lm(log_funding_per_capita ~ pct_population_disadvantaged + pa_disasters + eal_score, data = combined)

territory_table <- combined_all %>%
  filter(is_territory) %>%
  arrange(desc(funding_per_capita)) %>%
  select(state, pct_population_disadvantaged, funding_per_capita, population)

results_txt <- c(
  "NATIONAL FUNDING-VS-VULNERABILITY ANALYSIS",
  paste("Primary sample: 50 states + DC (n =", nrow(combined), ")"),
  "Territories (Puerto Rico, Guam, Virgin Islands, American Samoa, N. Mariana",
  "Islands) are excluded from the primary analysis and reported separately",
  "below, because their small populations turn modest dollar amounts into",
  "extreme per-capita values that swamp a pooled regression.",
  "",
  "=== Correlations, 50 states + DC (vulnerability % vs. funding per capita) ===",
  paste("Pearson, raw dollars:         r =", round(cor_raw, 3)),
  paste("Pearson, log dollars:         r =", round(cor_log, 3)),
  paste("Spearman (rank), raw dollars: r =", round(cor_spearman, 3)),
  "",
  paste("For comparison, pooling territories back in inflates this to r =", round(cor_log_with_territories, 2),
        "-- driven almost entirely by 4-5 small territories, not a real relationship. See below."),
  "",
  "=== Model 1: log(funding per capita) ~ vulnerability % (uncontrolled), 50 states + DC ===",
  capture.output(summary(model_uncontrolled)),
  "",
  "=== Model 2: log(funding per capita) ~ vulnerability % + disaster count (controlled), 50 states + DC ===",
  capture.output(summary(model_controlled)),
  "",
  "=== Model 3: log(funding per capita) ~ vulnerability % + NRI Expected Annual Loss score (severity-weighted control), 50 states + DC ===",
  capture.output(summary(model_severity)),
  "",
  "=== Model 4: log(funding per capita) ~ vulnerability % + disaster count + NRI EAL score (both controls), 50 states + DC ===",
  capture.output(summary(model_both)),
  "",
  "=== Does controlling for disaster frequency/severity change the vulnerability coefficient? ===",
  paste("Uncontrolled coefficient on vulnerability %:                 ", round(coef(model_uncontrolled)["pct_population_disadvantaged"], 4)),
  paste("Controlled (disaster count) coefficient on vulnerability %:  ", round(coef(model_controlled)["pct_population_disadvantaged"], 4)),
  paste("Controlled (NRI severity) coefficient on vulnerability %:    ", round(coef(model_severity)["pct_population_disadvantaged"], 4)),
  paste("Controlled (both) coefficient on vulnerability %:            ", round(coef(model_both)["pct_population_disadvantaged"], 4)),
  paste("R-squared, uncontrolled:          ", round(summary(model_uncontrolled)$r.squared, 3)),
  paste("R-squared, disaster-count control:", round(summary(model_controlled)$r.squared, 3)),
  paste("R-squared, NRI-severity control:  ", round(summary(model_severity)$r.squared, 3)),
  paste("R-squared, both controls:         ", round(summary(model_both)$r.squared, 3)),
  "",
  "=== Territories, reported separately (not in the regression above) ===",
  capture.output(print(territory_table, n = Inf))
)

writeLines(results_txt, "national_analysis/regression_summary.txt")
cat(paste(results_txt, collapse = "\n"))
cat("\n\n")

# ---- 3. Figure: 50 states + DC (primary trend), 6-state set highlighted,
#          territories shown as hollow triangles for context but excluded
#          from the fitted trend line ----

COL_OTHER <- "#b7cdb0"
COL_SIX <- "#e34948"
COL_TREND <- "#2a78d6"
COL_TERRITORY <- "#8a6fb0"

p <- ggplot(combined, aes(x = pct_population_disadvantaged, y = funding_per_capita)) +
  geom_smooth(method = "lm", se = TRUE, color = COL_TREND, fill = COL_TREND, alpha = 0.12, linewidth = 0.9) +
  geom_point(aes(color = in_six_state_set, size = in_six_state_set), alpha = 0.85) +
  geom_point(
    data = filter(combined_all, is_territory),
    shape = 17, color = COL_TERRITORY, size = 2.6, alpha = 0.9
  ) +
  geom_text_repel(
    data = filter(combined, in_six_state_set),
    aes(label = state), size = 3.4, color = "#1f2a22", fontface = "bold",
    max.overlaps = 20, seed = 42
  ) +
  geom_text_repel(
    data = filter(combined_all, is_territory),
    aes(label = state), size = 3, color = COL_TERRITORY, fontface = "italic",
    max.overlaps = 20, seed = 42
  ) +
  scale_color_manual(values = c(`FALSE` = COL_OTHER, `TRUE` = COL_SIX), guide = "none") +
  scale_size_manual(values = c(`FALSE` = 2, `TRUE` = 3.2), guide = "none") +
  scale_y_log10(labels = scales::dollar_format()) +
  labs(
    title = "Funding vs. vulnerability: no national relationship among the 50 states",
    subtitle = paste0(
      "Pearson r = ", round(cor_log, 2), " (log dollars, not significant) across the 50 states + DC - vulnerability\n",
      "does not predict per-capita funding nationally. Red points are the eight case-study states; purple\n",
      "triangles are territories (excluded from the trend line - their tiny populations inflate per-capita\n",
      "figures and would otherwise create a misleading positive correlation; see regression_summary.txt)."
    ),
    x = "% of population in CEJST-disadvantaged tracts",
    y = "Federal funding per capita, 2017-2026 (log scale)",
    caption = "Sources: OpenFEMA Public Assistance & Hazard Mitigation (2017-2026); CEJST (PEDP mirror, v2.0)."
  ) +
  theme_minimal(base_size = 12) +
  theme(
    plot.title = element_text(face = "bold", size = 13.5),
    plot.subtitle = element_text(size = 9.5, color = "grey30"),
    plot.caption = element_text(size = 8, color = "grey50", hjust = 0),
    panel.grid.minor = element_blank()
  )

ggsave("national_analysis/national_funding_vulnerability.png", p, width = 9, height = 6.5, dpi = 200, bg = "white")

cat("\nSaved: national_analysis/national_funding_vulnerability.png\n")
cat("Saved: national_analysis/national_funding_vulnerability_table.csv\n")
cat("Saved: national_analysis/regression_summary.txt\n")
