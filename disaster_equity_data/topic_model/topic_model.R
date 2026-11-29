suppressPackageStartupMessages({
  library(tm)
  library(topicmodels)
  library(tidytext)
  library(dplyr)
  library(stringr)
  library(readr)
  library(tidyr)
})

set.seed(42)
base <- "/Users/natalieesquivel/Downloads/AppliedAIProject/disaster_equity_data/topic_model"
setwd(base)

manifest <- read_csv("manifest.csv", show_col_types = FALSE)

docs <- manifest %>%
  rowwise() %>%
  mutate(path = file.path("raw_text", paste0(id, ".txt"))) %>%
  ungroup() %>%
  filter(file.exists(path)) %>%
  mutate(text = sapply(path, function(p) paste(readLines(p, warn = FALSE), collapse = " ")))

cat("Loaded", nrow(docs), "documents\n")

# VectorSource() would otherwise inherit document names from the `path`
# column (via rowwise/sapply), breaking later document-index joins.
docs$text <- unname(docs$text)

# tm's removePunctuation only strips ASCII punctuation; letters/press
# releases are full of curly quotes, em-dashes, and bullets that would
# otherwise survive into the term list as noise.
docs$text <- docs$text %>%
  str_replace_all("[‘’“”]", "'") %>%
  str_replace_all("[–—]", " ") %>%
  str_replace_all("[•§]", " ")

# Procedural/legal boilerplate terms that would otherwise dominate topics
# drawn from bills, GAO reports, and press-release boilerplate rather than
# reflecting substantive content.
custom_stop <- c(
  "shall", "section", "whereas", "pursuant", "hereby", "state", "states",
  "county", "counties", "president", "governor", "senator", "senators",
  "representative", "representatives", "congress", "congressional",
  "office", "press", "release", "letter", "today", "washington", "dear",
  "act", "bill", "code", "chapter", "subsection", "paragraph", "page",
  "federal", "government", "program", "programs", "fema", "report",
  "gao", "recommendation", "recommendations", "found", "also", "said",
  "will", "may", "can", "one", "two", "three", "per", "january",
  "february", "march", "april", "may", "june", "july", "august",
  "september", "october", "november", "december", "mississippi",
  "louisiana", "kentucky", "oklahoma", "arkansas", "virginia", "west",
  "alabama", "mexico"
)

corpus <- Corpus(VectorSource(docs$text))
corpus <- tm_map(corpus, content_transformer(tolower))
corpus <- tm_map(corpus, removePunctuation)
corpus <- tm_map(corpus, removeNumbers)
corpus <- tm_map(corpus, removeWords, c(stopwords("english"), custom_stop))
corpus <- tm_map(corpus, stripWhitespace)

dtm <- DocumentTermMatrix(corpus, control = list(wordLengths = c(3, Inf)))
# Drop terms that are too rare (appear in <2 docs) or nearly universal (>90% of docs)
dtm <- removeSparseTerms(dtm, 0.98)

row_totals <- apply(dtm, 1, sum)
dtm <- dtm[row_totals > 0, ]
docs <- docs[row_totals > 0, ]

cat("DTM dims:", nrow(dtm), "docs x", ncol(dtm), "terms\n")

K <- 8
lda <- LDA(dtm, k = K, method = "Gibbs", control = list(seed = 42, iter = 2000, burnin = 500))

# Top terms per topic
top_terms <- tidy(lda, matrix = "beta") %>%
  group_by(topic) %>%
  slice_max(beta, n = 12) %>%
  ungroup() %>%
  arrange(topic, -beta)

write_csv(top_terms, "topic_top_terms.csv")

# Document-topic proportions
doc_topics <- tidy(lda, matrix = "gamma") %>%
  mutate(document = as.integer(document)) %>%
  left_join(
    docs %>% mutate(document = row_number()) %>% select(document, id, state, title),
    by = "document"
  )

doc_dominant <- doc_topics %>%
  group_by(document) %>%
  slice_max(gamma, n = 1) %>%
  ungroup() %>%
  select(id, state, title, dominant_topic = topic, gamma)

write_csv(doc_dominant, "document_dominant_topic.csv")

# Topic prevalence by state (average gamma per state per topic)
state_topic <- doc_topics %>%
  group_by(state, topic) %>%
  summarise(mean_gamma = mean(gamma), .groups = "drop") %>%
  pivot_wider(names_from = topic, values_from = mean_gamma, names_prefix = "topic_")

write_csv(state_topic, "state_topic_prevalence.csv")

cat("\n=== TOP TERMS PER TOPIC ===\n")
for (t in 1:K) {
  terms <- top_terms %>% filter(topic == t) %>% pull(term)
  cat(sprintf("Topic %d: %s\n", t, paste(terms, collapse = ", ")))
}

cat("\n=== DOCUMENT COUNT PER DOMINANT TOPIC ===\n")
print(table(doc_dominant$dominant_topic))

cat("\nSaved: topic_top_terms.csv, document_dominant_topic.csv, state_topic_prevalence.csv\n")
