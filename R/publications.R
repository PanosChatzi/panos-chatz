# Prints the references in a .bib file grouped under year headings, newest first.
# Formatting is done by pandoc, which ships with Quarto, so no extra R packages are needed.
render_by_year <- function(bib_file, highlight = NULL, csl = "publications.csl", links_file = "links.csv", topics_file = "topics.csv") {
  links <- read.csv(links_file, encoding = "UTF-8", stringsAsFactors = FALSE)
  placed <- logical(nrow(links))
  lines <- readLines(bib_file, encoding = "UTF-8", warn = FALSE)
  starts <- cumsum(grepl("^[ \t]*@", lines))
  entries <- vapply(split(lines[starts > 0], starts[starts > 0]), paste, character(1), collapse = "\n")

  year <- sub("(?is).*?\\byear\\s*=\\s*[{\"]?(\\d{4}).*", "\\1", entries, perl = TRUE)
  year[!grepl("^\\d{4}$", year)] <- "Undated"

  # Topics for the filter buttons (used by filters.html).
  topics <- read.csv(topics_file, encoding = "UTF-8", stringsAsFactors = FALSE)
  found <- vapply(topics$doi, function(d) any(grepl(d, entries, fixed = TRUE)), logical(1))
  if (!all(found)) stop("topics.csv has DOIs that match no paper: ", paste(topics$doi[!found], collapse = ", "))
  untagged <- sum(!vapply(entries, function(e) any(vapply(topics$doi, grepl, logical(1), x = e, fixed = TRUE)), logical(1)))
  if (untagged > 0) cat(untagged, "paper(s) have no topic in topics.csv\n", file = stderr())
  json <- paste0("{", paste(sprintf('"%s":"%s"', topics$doi, topics$topic), collapse = ","), "}")
  cat('\n```{=html}\n<div class="pub-filters" role="group" aria-label="Filter publications" hidden></div>\n',
      '<p class="pub-count" aria-live="polite"></p>\n',
      '<script type="application/json" id="pub-topics">', json, '</script>\n```\n', sep = "")

  pandoc <- Sys.getenv("RSTUDIO_PANDOC")
  pandoc <- if (nzchar(pandoc)) file.path(pandoc, "pandoc") else "pandoc"

  for (y in sort(unique(year), decreasing = TRUE)) {
    subset_bib <- tempfile(fileext = ".bib")
    writeLines(enc2utf8(entries[year == y]), subset_bib, useBytes = TRUE)
    source_md <- tempfile(fileext = ".md")
    writeLines(c("---", paste0("bibliography: '", gsub("\\\\", "/", subset_bib), "'"),
                 paste0("csl: '", gsub("\\\\", "/", normalizePath(csl)), "'"),
                 "nocite: '@*'", "link-citations: false", "---"), source_md)
    html <- system2(pandoc, c(shQuote(source_md), "--citeproc", "--to=html", "--wrap=none"), stdout = TRUE)
    Encoding(html) <- "UTF-8"
    if (!is.null(attr(html, "status"))) stop("pandoc could not read the entries for ", y)
    html <- paste(html, collapse = "\n")
    if (!is.null(highlight)) html <- gsub(highlight, "<strong>\\1</strong>", html)
    # Add a button after the DOI of each paper listed in links.csv.
    for (i in seq_len(nrow(links))) {
      doi_end <- paste0(">https://doi.org/", links$doi[i], "</a>")
      if (!grepl(doi_end, html, fixed = TRUE)) next
      button <- sprintf(' <a class="paper-link" href="%s">%s</a>', links$url[i], gsub("&", "&amp;", links$label[i]))
      html <- sub(doi_end, paste0(doi_end, button), html, fixed = TRUE)
      placed[i] <- TRUE
    }
    # Entry ids repeat between years, so drop the wrapper id pandoc adds.
    html <- sub('id="refs" ', "", html, fixed = TRUE)
    cat("\n## ", y, "\n\n```{=html}\n", html, "\n```\n", sep = "")
  }
  if (!all(placed)) stop("links.csv has DOIs that match no paper: ", paste(links$doi[!placed], collapse = ", "))
}
