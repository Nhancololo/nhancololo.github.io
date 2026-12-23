# Site builder. Usage: Rscript R/build.R [section ...]
source(file.path("R", "pages.R"), encoding = "UTF-8")
source(file.path("R", "cv.R"), encoding = "UTF-8")

pages <- c("index", "publications", "presentations", "teaching",
           "materials", "news", "cv", "contact")

# pages that show the content of each data file
uses <- list(
  site = pages, ui = pages,
  places = c("index", "contact"),
  news = c("index", "news"),
  publications = c("index", "publications"),
  books = c("index", "publications"),
  presentations = "presentations",
  teaching = "teaching",
  materials = "materials",
  cv = c("index", "cv")
)

read_data <- function() {
  files <- list.files("data", "\\.yml$", full.names = TRUE)
  out <- lapply(files, function(f) {
    yaml::read_yaml(f, fileEncoding = "UTF-8")
  })
  names(out) <- sub("\\.yml$", "", basename(files))
  out
}

nav_links <- function(ctx, page) {
  item <- function(p) {
    cur <- if (p == page) " aria-current=\"page\"" else ""
    sprintf("<li><a href=\"%s.html\"%s>%s</a></li>", p, cur, ctx$label(p))
  }
  join(pages[-1], item)
}

head_tags <- function(ctx, page) {
  s <- ctx$data$site
  title <- if (page == "index") s$name
           else paste(ctx$label(page), s$name, sep = " | ")
  desc <- paste(pick(s$position, ctx$lang), pick(s$affiliation, ctx$lang),
                sep = ", ")
  alt <- sprintf(
    "<link rel=\"alternate\" hreflang=\"%s\" href=\"%s/%s%s.html\">",
    c("en", "pt"), s$url, c("", "pt/"), page
  )
  css <- c("vendor/maplibre-gl.css", "style.css")
  if (page != "index") css <- "style.css"
  c("<meta charset=\"utf-8\">",
    "<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">",
    tag("title", esc(title)),
    sprintf("<meta name=\"description\" content=\"%s\">", esc(desc)),
    alt,
    sprintf("<link rel=\"stylesheet\" href=\"%sassets/%s\">", ctx$root, css))
}

# GoatCounter, plus the public totals shown at the foot of each page
counter <- function(code, root) {
  if (is.null(code) || !nzchar(code)) return("")
  c(sprintf(paste0("<script data-goatcounter=\"https://%s.goatcounter.com/",
                   "count\" async src=\"https://gc.zgo.at/count.js\">",
                   "</script>"), code),
    sprintf("<script src=\"%sassets/visits.js\" data-name=\"site\" defer>%s",
            root, "</script>"))
}

layout <- function(ctx, page, body) {
  s <- ctx$data$site
  other <- if (ctx$lang == "en") paste0("pt/", page) else paste0("../", page)
  paste(c(
    "<!doctype html>",
    sprintf("<html lang=\"%s\">", ctx$lang),
    tag("head", paste(head_tags(ctx, page), collapse = "\n")),
    "<body>",
    sprintf("<a class=\"skip\" href=\"#main\">%s</a>", ctx$label("skip")),
    "<header><div class=\"wrap\">",
    sprintf("<a class=\"name\" href=\"index.html\">%s</a>", esc(s$name)),
    sprintf("<button type=\"button\" id=\"menu\" aria-expanded=\"false\">%s%s",
            ctx$label("menu"), "</button>"),
    "<nav><ul>", nav_links(ctx, page), "</ul></nav>",
    sprintf("<a class=\"lang\" lang=\"%s\" href=\"%s.html\">%s</a>",
            if (ctx$lang == "en") "pt" else "en", other, ctx$label("switch")),
    "</div></header>",
    sprintf("<main id=\"main\" class=\"wrap %s\">", page), body, "</main>",
    "<footer><div class=\"wrap\">",
    tag("p", esc(s$name), ". ", ctx$label("updated"), ": ",
        nice_date(format(Sys.Date()), ctx$lang), "."),
    "</div></footer>",
    sprintf("<script src=\"%sassets/site.js\" defer></script>", ctx$root),
    counter(s$goatcounter, ctx$root),
    "</body></html>"
  ), collapse = "\n")
}

context <- function(data, lang) {
  list(data = data, lang = lang,
       root = if (lang == "en") "" else "../",
       label = function(key) esc(data$ui[[key]][[lang]]))
}

write_utf8 <- function(text, path) {
  dir.create(dirname(path), showWarnings = FALSE, recursive = TRUE)
  writeLines(enc2utf8(text), path, useBytes = TRUE)
}

build_page <- function(page, data, lang) {
  ctx <- context(data, lang)
  body <- get(paste0("page_", page))(ctx)
  dir <- if (lang == "en") "_site" else file.path("_site", "pt")
  write_utf8(layout(ctx, page, body), file.path(dir, paste0(page, ".html")))
}

# old addresses keep working
redirects <- c("Consulting" = "contact", "availability" = "contact")

write_extras <- function(data) {
  for (old in names(redirects)) {
    to <- paste0(redirects[[old]], ".html")
    write_utf8(sprintf(paste0(
      "<!doctype html><meta charset=\"utf-8\">",
      "<meta http-equiv=\"refresh\" content=\"0; url=%s\">",
      "<a href=\"%s\">%s</a>"), to, to, to),
      file.path("_site", paste0(old, ".html")))
  }
  urls <- sprintf("<url><loc>%s/%s%s.html</loc></url>", data$site$url,
                  rep(c("", "pt/"), each = length(pages)), pages)
  write_utf8(c("<?xml version=\"1.0\" encoding=\"UTF-8\"?>",
               "<urlset xmlns=\"http://www.sitemaps.org/schemas/sitemap/0.9\">",
               urls, "</urlset>"), "_site/sitemap.xml")
  write_utf8("", "_site/.nojekyll")
}

copy_tree <- function(from, to) {
  files <- list.files(from, recursive = TRUE, all.files = TRUE)
  for (f in files) {
    dest <- file.path(to, f)
    dir.create(dirname(dest), showWarnings = FALSE, recursive = TRUE)
    file.copy(file.path(from, f), dest, overwrite = TRUE, copy.date = TRUE)
  }
}

# every local file named in the data must exist
missing_files <- function(data) {
  urls <- unlist(data, use.names = TRUE)
  urls <- urls[grepl("(url|pdf|cover)[0-9]*$", names(urls))]
  local <- urls[!grepl("^(https?:|mailto:)", urls)]
  local[!file.exists(file.path("static", local))]
}

build <- function(sections = character(), strict = TRUE) {
  data <- read_data()
  unknown <- setdiff(sections, c(names(uses), "pdf"))
  if (length(unknown)) stop("unknown section: ", toString(unknown))
  lost <- missing_files(data)
  if (length(lost)) {
    msg <- paste(c("files not found in static/:", unique(lost)),
                 collapse = "\n  ")
    if (strict) stop(msg) else warning(msg, call. = FALSE)
  }
  todo <- if (length(sections)) unique(unlist(uses[sections])) else pages
  for (lang in c("en", "pt")) {
    for (page in todo) build_page(page, data, lang)
  }
  copy_tree("assets", "_site/assets")
  if (!length(sections)) copy_tree("static", "_site")
  write_extras(data)
  if (!length(sections) || any(c("cv", "pdf", "publications") %in% sections))
    build_cv(data)
  message("built: ", toString(todo))
}

# ---- quick updates -----------------------------------------------------

append_entry <- function(entry, file) {
  text <- yaml::as.yaml(list(entry), indent.mapping.sequence = TRUE)
  cat(enc2utf8(text), file = file, append = TRUE, sep = "")
  message("added to ", file)
}

add_news <- function(en, pt, date = format(Sys.Date()), url = NULL) {
  entry <- list(date = date, text = list(en = en, pt = pt), url = url)
  append_entry(Filter(Negate(is.null), entry), "data/news.yml")
}

crossref_entry <- function(m, status) {
  authors <- paste(m$author$family,
                   gsub("([[:upper:]])[^ -]*", "\\1.", m$author$given))
  details <- paste(c(
    if (!is.null(m$volume))
      paste0(m$volume, if (!is.null(m$issue)) paste0("(", m$issue, ")")),
    m$`article-number`, m$page
  ), collapse = ", ")
  title <- gsub("<[^>]+>", "", m$title[1])
  entry <- list(title = title, authors = as.list(authors),
                journal = m$`container-title`[1],
                year = m$issued$`date-parts`[1, 1],
                details = details, status = status, doi = m$DOI)
  Filter(function(x) length(x) && !identical(x, ""), entry)
}

add_publication <- function(doi, status = "published") {
  url <- paste0("https://api.crossref.org/works/", utils::URLencode(doi))
  m <- jsonlite::fromJSON(url)$message
  append_entry(crossref_entry(m, status), "data/publications.yml")
}

move_to <- function(place_id) {
  ids <- map_chr(read_data()$places, function(p) p$id)
  if (!place_id %in% ids) stop("add ", place_id, " to data/places.yml first")
  x <- readLines("data/site.yml", encoding = "UTF-8")
  x <- sub("^current_place:.*", paste("current_place:", place_id), x)
  write_utf8(x, "data/site.yml")
}

if (sys.nframe() == 0) {
  args <- commandArgs(trailingOnly = TRUE)
  build(args)
}
