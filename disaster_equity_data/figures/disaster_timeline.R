# Per-disaster timeline for the 8 case-study states: when did each
# declared disaster happen, what hazard type, and how much combined
# PA + HMA federal funding did it bring. Built from the raw OpenFEMA
# pulls (PA has real declaration dates; HMA only has fiscal year, so
# HMA dollars are joined onto PA's disaster number/date where a match
# exists -- a disaster with HMA funding but no matching PA record in
# this pull is dropped from the combined total, a known undercount
# documented below).
suppressPackageStartupMessages({
  library(readr); library(dplyr); library(jsonlite); library(ggplot2); library(scales)
})

base <- "/Users/natalieesquivel/Downloads/AppliedAIProject/disaster_equity_data"
setwd(base)
dir.create("figures", showWarnings = FALSE)

case_study_states <- c("Louisiana", "Kentucky", "Mississippi", "Oklahoma",
                        "West Virginia", "Arkansas", "New Mexico", "Alabama")

pa <- stream_in(file("data/openfema/pa_2017_2026_raw.jsonl"), verbose = FALSE)
hma <- stream_in(file("data/openfema/hma_2017_2026_raw.jsonl"), verbose = FALSE)

pa_disasters <- pa %>%
  filter(state %in% case_study_states) %>%
  mutate(disasterNumber = as.character(disasterNumber)) %>%
  group_by(state, disasterNumber, declarationDate, incidentType) %>%
  summarise(pa_total = sum(federalObligatedAmount, na.rm = TRUE), .groups = "drop")

hma_disasters <- hma %>%
  filter(subapplicantState %in% case_study_states) %>%
  mutate(disasterNumber = as.character(disasterNumber)) %>%
  group_by(state = subapplicantState, disasterNumber) %>%
  summarise(hma_total = sum(federalShareAmount, na.rm = TRUE), .groups = "drop")

timeline <- pa_disasters %>%
  left_join(hma_disasters, by = c("state", "disasterNumber")) %>%
  mutate(
    hma_total = coalesce(hma_total, 0),
    total_funding = pa_total + hma_total,
    declarationDate = as.Date(declarationDate)
  ) %>%
  arrange(state, declarationDate)

write_csv(timeline, "figures/disaster_timeline_table.csv")
cat("Wrote", nrow(timeline), "disaster records across", n_distinct(timeline$state), "states\n")

# Order states by their most recent disaster's vulnerability rank isn't
# available here; order by state name reversed so the plot reads top
# to bottom alphabetically for a stable, reproducible layout.
timeline$state <- factor(timeline$state, levels = rev(sort(case_study_states)))

hazard_colors <- c(
  "Severe Storm(s)" = "#2a78d6", "Flood" = "#35608f", "Hurricane" = "#b23b3a",
  "Tornado" = "#9a6a16", "Severe Ice Storm" = "#3f8f52", "Fire" = "#e34948",
  "Biological" = "#7c897a", "Winter Storm" = "#5a7fb8"
)

p <- ggplot(timeline, aes(x = declarationDate, y = state, size = total_funding, color = incidentType)) +
  geom_point(alpha = 0.75) +
  scale_size_area(max_size = 12, labels = scales::dollar_format(scale = 1e-6, suffix = "M"), name = "Combined federal funding") +
  scale_color_manual(values = hazard_colors, name = "Primary hazard", na.value = "grey60") +
  scale_x_date(date_breaks = "1 year", date_labels = "%Y") +
  labs(
    title = "Declared disasters by state, 2017-2026",
    subtitle = "Each point is one declared disaster; size is combined PA + HMA federal funding, color is hazard type",
    x = NULL, y = NULL,
    caption = "Source: OpenFEMA Public Assistance & Hazard Mitigation raw pulls. HMA dollars are matched to PA records by disaster number;\na disaster with HMA funding but no matching PA record in this pull is undercounted here."
  ) +
  theme_minimal(base_size = 12) +
  theme(
    plot.title = element_text(face = "bold", size = 14),
    plot.subtitle = element_text(color = "grey30", size = 10),
    plot.caption = element_text(color = "grey50", size = 7.5, hjust = 0),
    panel.grid.minor = element_blank(),
    legend.position = "right"
  )

ggsave("figures/disaster_timeline.png", p, width = 11, height = 6, dpi = 200, bg = "white")
cat("Saved figures/disaster_timeline.png\n")
