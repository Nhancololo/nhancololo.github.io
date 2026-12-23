# CV in PDF, written from the same data as the pages
tex <- function(x) {
  x <- gsub("([&%$#_])", "\\\\\\1", as.character(x))
  gsub("–", "--", x, fixed = TRUE)
}

tex_link <- function(url, label) {
  if (is.null(url)) return(label)
  sprintf("\\href{%s}{%s}", gsub("([%#])", "\\\\\\1", url), label)
}

tex_rows <- function(rows) {
  row <- function(r) {
    text <- tex(pick(r$what, "en"))
    text <- tex_link(r$url, text)
    more <- c(if (!is.null(r$where)) tex(r$where),
              if (!is.null(r$note)) tex(pick(r$note, "en")))
    text <- paste(c(sprintf("\\textbf{%s}", text), more), 
                  collapse = "\\newline ")
    paste0(tex(pick(r$when, "en")), " & ", text, " \\\\[0.4em]")
  }
  c("\\begin{longtable}{@{}p{0.15\\textwidth}p{0.81\\textwidth}@{}}",
    map_chr(rows, row), "\\end{longtable}")
}

tex_pub <- function(p) {
  names <- tex(p$authors)
  me <- grepl("^Nhancololo", names)
  names[me] <- sprintf("\\textbf{%s}", names[me])
  where <- c(if (!is.null(p$journal)) sprintf("\\emph{%s}", tex(p$journal)),
             tex(c(p$publisher, p$details, p$year)))
  url <- pub_url(p)
  authors <- sub("\\.(\\}?)$", "\\1", paste(names, collapse = ", "))
  parts <- c(authors, tex(p$title),
             paste(where, collapse = ", "),
             if (!is.null(url))
               tex_link(url, if (!is.null(p$doi)) tex(p$doi) else "link"))
  paste("\\item", paste(parts[nzchar(parts)], collapse = ". "))
}

tex_list <- function(title, items) {
  if (!length(items)) return(character())
  c(sprintf("\\subsection*{%s}", title), "\\begin{enumerate}",
    map_chr(items, tex_pub), "\\end{enumerate}")
}

tex_talk <- function(p) {
  text <- paste(c(sub("\\.$", "", tex(p$authors)), 
                  tex_link(p$url, tex(p$title)),
                  if (nzchar(p$event)) tex(p$event)), collapse = ". ")
  paste("\\item", paste0(p$year, ". ", text, "."))
}

# links inside the PDF must be complete addresses
absolute <- function(x, base) {
  if (!is.list(x)) return(x)
  if (!is.null(x$url) && !grepl("^(https?:|mailto:)", x$url))
    x$url <- paste0(base, "/", x$url)
  lapply(x, absolute, base)
}

cv_body <- function(data) {
  section <- function(title, key) {
    c(sprintf("\\section*{%s}", title), tex_rows(data$cv[[key]]))
  }
  by_status <- function(s) {
    sorted_pubs(Filter(function(p) p$status == s, data$publications))
  }
  talks <- function(kind, title) {
    x <- Filter(function(p) p$kind == kind, data$presentations)
    c(sprintf("\\subsection*{%s}", title), "\\begin{itemize}",
      map_chr(x, tex_talk), "\\end{itemize}")
  }
  books <- Filter(function(b) !isTRUE(b$software), data$books)
  c(section("Education", "education"),
    section("Appointments", "appointments"),
    section("Honors and awards", "awards"),
    "\\section*{Publications}",
    tex_list("Journal articles", by_status("published")),
    tex_list("In press and accepted",
             c(by_status("in_press"), by_status("accepted"))),
    tex_list("Books", books),
    tex_list("Submitted or under revision", by_status("review")),
    tex_list("In preparation", by_status("preparation")),
    "\\section*{Presentations}",
    talks("talk", "Talks"), talks("poster", "Posters"),
    section("Additional training", "training"),
    section("Advising", "advising"),
    section("Event organisation", "service"),
    section("Events attended", "events"),
    "\\section*{Tools}", "\\begin{itemize}",
    paste("\\item", tex(unlist(data$cv$skills))), "\\end{itemize}")
}

build_cv <- function(data) {
  if (!requireNamespace("tinytex", quietly = TRUE)) {
    message("CV PDF skipped: install.packages('tinytex')")
    return(invisible())
  }
  s <- data$site
  data <- absolute(data, s$url)
  head <- readLines("cv/main.tex", encoding = "UTF-8")
  links <- map_chr(s$links, function(l) tex_link(l$url, tex(l$label)))
  head <- sub("%%NAME%%", tex(s$name), head, fixed = TRUE)
  head <- sub("%%POSITION%%",
              tex(paste(s$position$en, s$affiliation$en, sep = ", ")),
              head, fixed = TRUE)
  head <- sub("%%LINKS%%",
              paste(c(links, unlist(s$emails)), collapse = " \\quad "),
              head, fixed = TRUE)
  dir.create("_cv", showWarnings = FALSE)
  file <- file.path("_cv", "cv.tex")
  write_utf8(c(head, cv_body(data), "\\end{document}"), file)
  pdf <- tryCatch(tinytex::pdflatex(file), error = function(e) {
    message("CV PDF failed: ", conditionMessage(e))
    NULL
  })
  if (is.null(pdf)) return(invisible())
  # the old section files now hold the full CV
  names <- c(s$cv_file, "Publications.pdf", "TALKS.pdf", "POSTER.pdf",
             "advising.pdf")
  file.copy(pdf, file.path("_site", names), overwrite = TRUE)
}
