# RSS Scraper:

library(httr)
library(purrr)
library(tidyverse)
library(lubridate)
library(jsonlite)
library(knitr)
# I typically set the working directory to a folder in Obsidian. 
wd_path = "C:/Users/rmpik/Desktop/Yale/Dissertation/RSS Feeds"

# Check for Log:
if("doi_log.csv" %in% list.files(path = wd_path)){
 existing_log = read.csv(file = paste0(wd_path, "/doi_log.csv"))
 cat("DOI Log Loaded.")
 }else{
   existing_log = as.data.frame(tribble(~published_online, ~doi))
   write.csv(existing_log, file = paste0(wd_path, "/doi_log.csv"))
   cat("DOI Log Created.")       
 }

# Step 1: Read in Dataframe of ISSNs to identify journals

issn_df = as.data.frame(tribble(
  ~issn, ~name,
  # --- Political science ---
  "0003-0554", "American Political Science Review",
  "0092-5853", "American Journal of Political Science",
  "0022-3816", "Journal of Politics",
  "0007-1234", "British Journal of Political Science",
  "0020-8183", "International Organization",
  "0043-8871", "World Politics",
  "1047-1987", "Political Analysis",
  "0010-4140", "Comparative Political Studies",
  "1554-0626", "Quarterly Journal of Political Science",
  "1537-5927", "Perspectives on Politics",
  "2049-8470", "Political Science Research and Methods",
  "0304-4130", "European Journal of Political Research",
  "0020-8833", "International Studies Quarterly",
  "1094-2939", "Annual Review of Political Science",
  "1466-4526", "Review of International Political Economy",
  "1559-7431", "Review of International Organizations",
  "0140-2382", "West European Politics",
  "1466-4429", "Journal of European Public Policy",
  "0021-9886", "Journal of Common Market Studies",
  "1743-8934", "Environmental Politics",
  "1752-7457", "Climate Policy",
  "1526-3800", "Global Environmental Politics",
  "0261-3794", "Electoral Studies",
  "2053‑1680", "Research and Politics",
  # --- Economics ---
  "0002-8282", "American Economic Review",
  "0012-9682", "Econometrica",
  "0022-3808", "Journal of Political Economy",
  "0033-5533", "Quarterly Journal of Economics",
  "0034-6527", "Review of Economic Studies",
  "0022-0515", "Journal of Economic Literature",
  "0895-3309", "Journal of Economic Perspectives",
  "0034-6535", "Review of Economics and Statistics",
  "0304-4076", "Journal of Econometrics",
  "0013-0133", "Economic Journal",
  # --- General Interest ---
  "1091-6490", "PNAS",
  "1758‑6798", "Nature Climate Change",
  "2058-7546", "Nature Energy",
  #"1873-6777", "Energy Policy",
  #"2214-6326", "Energy Research and Social Science"
))
# Dates:
start_date = lubridate::as_date(Sys.Date())-7
finish_date = lubridate::as_date(Sys.Date())

urls = paste0("https://api.crossref.org/journals/", 
              issn_df$issn,
              "/works?filter=from-created-date:",
              start_date,
              ",until-created-date:",
              finish_date,
              "&select=DOI,title,author,abstract,created,ISSN")

# Step 2: Iterate over unique ISSNs
journal_entries = list()
for(i in 1:length(urls)){
  request = GET(urls[i]) %>% 
    content(as = "text", encoding = "UTF-8") %>% 
    fromJSON(simplifyVector = F)
  if(request$message$`total-results` == 0){cat(issn_df$name[i], "has no new articles.\n")}else{
  journal_entries[[i]] = request$message$items %>% 
    map_dfr(\(x) tibble(
      doi = x$DOI,
      title = pluck(x, "title", 1, .default = NA_character_),
      authors = x$author |>
        map_chr(\(a) stringr::str_squish(paste0(a$given," ", a$family))) |>
        stringr::str_flatten("; "),
      published_online = pluck(x, "created", "date-time", .default = NA_character_) |> lubridate::as_date(),
      issn = unlist(x$ISSN),
      journal = NA
    )) %>% 
    left_join(x = ., y = issn_df, join_by(issn == issn))%>% 
    mutate(journal = coalesce(journal, name)) %>% 
    arrange(published_online) %>% 
    filter(!is.na(journal)) %>% 
    select(title, authors,published_online,journal,doi)
  cat(issn_df$name[i], "has", request$message$`total-results`, "new articles.\n")}
}

# Step 3: Build Dataframe

df = do.call(rbind, journal_entries) %>% 
  mutate(doi = paste0("https://doi.org/", doi)) %>% 
  filter(!(doi %in% existing_log$doi))

# Add New Entries into the log: 
write.csv(file = paste0(wd_path, "/doi_log.csv"), x = df[,c("published_online", "doi")],
          append = T)

# Build Markdown:

# Set up link structure for markdown file:
df = df %>% 
  mutate(title = paste0("[", title, "](", doi, ")")) %>% 
  select(title, authors, journal, published_online)
writeLines(kable(df, format = "markdown"), paste0(wd_path, "/RSS-Digest ", finish_date, ".md"))
