# HTML pieces and pages
esc <- function(x) {
  x <- gsub("&", "&amp;", as.character(x), fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  gsub("\"", "&quot;", x, fixed = TRUE)
}

md <- function(x) {
  gsub("\\[([^]]+)\\]\\(([^) ]+)\\)", "<a href=\"\\2\">\\1</a>", esc(x))
}

pick <- function(x, lang) {
  if (is.list(x) && !is.null(x[[lang]])) x[[lang]] else x
}

tag <- function(name, ..., class = NULL) {
  cls <- if (is.null(class)) "" else sprintf(" class=\"%s\"", class)
  paste0("<", name, cls, ">", paste0(c(...), collapse = ""), "</", name, ">")
}

map_chr <- function(x, f, ...) vapply(x, f, character(1), ...)
join <- function(x, f, ...) paste(map_chr(x, f, ...), collapse = "\n")

href <- function(url, root) {
  if (grepl("^(https?:|mailto:|#)", url)) url else paste0(root, url)
}

a <- function(url, label, root = "") {
  sprintf("<a href=\"%s\">%s</a>", esc(href(url, root)), label)
}

month_names <- list(
  en = month.name,
  pt = c("Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho", "Julho",
         "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro")
)

nice_date <- function(d, lang) {
  p <- as.integer(strsplit(as.character(d), "-")[[1]])
  if (length(p) == 1) return(as.character(p))
  m <- month_names[[lang]][p[2]]
  sep <- if (lang == "pt") " de " else " "
  if (length(p) == 2) return(paste0(m, sep, p[1]))
  paste0(p[3], sep, m, sep, p[1])
}

author_line <- function(authors) {
  x <- esc(authors)
  me <- grepl("^Nhancololo", x)
  x[me] <- tag("strong", x[me])
  paste(x, collapse = ", ")
}

pub_url <- function(p) {
  if (!is.null(p$doi)) paste0("https://doi.org/", p$doi) else p$url
}

pub_item <- function(p, ctx) {
  url <- pub_url(p)
  title <- esc(p$title)
  if (!is.null(url)) title <- a(url, title)
  where <- paste(c(if (!is.null(p$journal)) tag("em", esc(p$journal)),
                   esc(c(p$details, p$year))), collapse = ", ")
  doi <- if (!is.null(p$doi)) a(url, paste0("doi:", esc(p$doi)))
  extra <- if (!is.null(p$pdf)) a(p$pdf, "PDF", ctx$root)
  tag("li", tag("p", title, class = "title"),
      tag("p", author_line(p$authors)),
      if (nzchar(where) || !is.null(doi))
        tag("p", paste(c(where[nzchar(where)], doi, extra),
                       collapse = ". "), class = "meta"),
      class = "entry")
}

sorted_pubs <- function(pubs) {
  year <- vapply(pubs, function(p) as.numeric(c(p$year, 0)[1]), 0)
  pubs[order(-year)]
}

news_list <- function(news, ctx, n = Inf) {
  news <- news[order(map_chr(news, function(x) as.character(x$date)),
                     decreasing = TRUE)]
  item <- function(x) {
    text <- esc(pick(x$text, ctx$lang))
    if (!is.null(x$url)) text <- a(x$url, text, ctx$root)
    tag("li", tag("span", nice_date(x$date, ctx$lang), class = "when"),
        tag("p", text))
  }
  tag("ul", join(head(news, n), item), class = "dated")
}

scroll_box <- function(label, ...) {
  sprintf("<div class=\"scroll\" tabindex=\"0\" role=\"region\" %s>%s</div>",
          sprintf("aria-label=\"%s\"", esc(label)), paste0(...))
}

place_data <- function(ctx) {
  lapply(ctx$data$places, function(p) {
    list(id = p$id, city = p$city, lat = p$lat, lon = p$lon,
         now = identical(p$id, ctx$data$site$current_place))
  })
}

current_place <- function(ctx) {
  ids <- map_chr(ctx$data$places, function(p) p$id)
  p <- ctx$data$places[[match(ctx$data$site$current_place, ids)]]
  paste(p$city, pick(p$country, ctx$lang), sep = ", ")
}

map_block <- function(ctx) {
  L <- ctx$label
  stop_item <- function(p) {
    now <- identical(p$id, ctx$data$site$current_place)
    sprintf(paste0("<li%s><button type=\"button\" data-place=\"%s\">%s",
                   "</button>%s</li>"),
            if (now) " class=\"now\"" else "", p$id,
            paste0(tag("span", esc(pick(p$period, ctx$lang)), class = "when"),
                   tag("strong", esc(p$city))),
            tag("p", esc(pick(p$what, ctx$lang))))
  }
  json <- jsonlite::toJSON(place_data(ctx), auto_unbox = TRUE)
  paste0(
    tag("h2", L("path")),
    sprintf("<figure class=\"plate\"><div id=\"map\" aria-label=\"%s\"></div>",
            L("map_label")),
    sprintf("<button type=\"button\" id=\"map-all\">%s</button></figure>",
            L("whole_map")),
    tag("ol", join(ctx$data$places, stop_item), class = "stops"),
    sprintf("<script>window.PLACES=%s;window.MAP_STYLE=\"%s\";</script>",
            json, ctx$data$site$map_style),
    sprintf("<script src=\"%sassets/%s\" defer></script>", ctx$root,
            c("vendor/maplibre-gl.js", "land.js", "map.js")) |>
      paste(collapse = "")
  )
}

contact_links <- function(ctx) {
  s <- ctx$data$site
  links <- c(
    a(paste0("mailto:", s$emails[[1]]), ctx$label("email")),
    map_chr(s$links, function(l) a(l$url, esc(l$label))),
    a(s$cv_file, ctx$label("download_cv"), ctx$root)
  )
  tag("ul", paste0("<li>", links, "</li>", collapse = ""), class = "links")
}

intro_block <- function(ctx) {
  s <- ctx$data$site
  photo <- sprintf(
    "<img src=\"%s\" alt=\"%s\" width=\"220\" height=\"220\"%s>",
    href(s$photo, ctx$root), esc(s$name), " onerror=\"this.remove()\""
  )
  tag("div",
      tag("div", tag("h1", esc(s$name)),
          tag("p", esc(pick(s$position, ctx$lang)), ". ",
              esc(pick(s$affiliation, ctx$lang)), ".", class = "lead"),
          join(pick(s$bio, ctx$lang), function(p) tag("p", md(p))),
          contact_links(ctx)),
      tag("aside", photo,
          tag("p", ctx$label("now"), " ", esc(current_place(ctx)), ".",
              class = "where")),
      class = "intro")
}

cv_rows <- function(rows, ctx) {
  row <- function(r) {
    what <- esc(pick(r$what, ctx$lang))
    if (!is.null(r$url)) what <- a(r$url, what, ctx$root)
    tag("li", tag("span", esc(pick(r$when, ctx$lang)), class = "when"),
        tag("div", tag("p", what, class = "title"),
            if (!is.null(r$where)) tag("p", esc(r$where)),
            if (!is.null(r$note))
              tag("p", esc(pick(r$note, ctx$lang)), class = "meta")))
  }
  tag("ul", join(rows, row), class = "dated")
}

page_index <- function(ctx) {
  L <- ctx$label
  s <- ctx$data$site
  done <- Filter(function(p) p$status %in% c("published", "in_press"),
                 ctx$data$publications)
  pubs <- tag("ul", join(head(sorted_pubs(done), 4), pub_item, ctx),
              class = "entries")
  interests <- map_chr(s$interests, function(i) {
    tag("li", esc(pick(i, ctx$lang)))
  })
  paste0(
    intro_block(ctx),
    tag("section", map_block(ctx)),
    tag("div",
        tag("section", tag("h2", L("latest_news")),
            scroll_box(L("latest_news"), news_list(ctx$data$news, ctx)),
            tag("p", a("news.html", L("all_news")), class = "more")),
        tag("section", tag("h2", L("recent_pubs")),
            scroll_box(L("recent_pubs"), pubs),
            tag("p", a("publications.html", L("all_pubs")), class = "more")),
        class = "columns"),
    tag("section", tag("h2", L("book_title")),
        tag("ul", join(Filter(function(b) !is.null(b$cover), ctx$data$books),
                       book_item, ctx), class = "entries")),
    tag("section", tag("h2", L("research")),
        tag("p", esc(pick(s$interests_text, ctx$lang))),
        tag("ul", paste(interests, collapse = ""), class = "plain")),
    tag("section", tag("h2", L("awards")),
        cv_rows(ctx$data$cv$awards, ctx))
  )
}

cover_image <- function(b, ctx) {
  if (is.null(b$cover)) return("")
  alt <- paste(ctx$label("cover"), esc(b$title))
  img <- sprintf("<img src=\"%s\" alt=\"%s\" width=\"150\" height=\"212\">",
                 href(b$cover, ctx$root), alt)
  a(b$url, img, ctx$root)
}

book_item <- function(b, ctx) {
  title <- a(b$url, esc(b$title), ctx$root)
  if (isTRUE(b$software)) {
    return(tag("li", tag("p", title, class = "title"),
               tag("p", esc(pick(b$note, ctx$lang))), class = "entry"))
  }
  doi <- a(paste0("https://doi.org/", b$doi), paste0("doi:", esc(b$doi)))
  text <- tag("div", tag("p", title, class = "title"),
              tag("p", author_line(b$authors)),
              tag("p", esc(b$publisher), ", ", b$year, ". ", doi,
                  class = "meta"),
              tag("p", a(b$url, ctx$label("book"), ctx$root)))
  tag("li", cover_image(b, ctx), text, class = "entry book")
}

page_publications <- function(ctx) {
  L <- ctx$label
  group <- function(status) {
    x <- Filter(function(p) p$status == status, ctx$data$publications)
    if (!length(x)) return("")
    tag("section", tag("h2", L(status)),
        tag("ul", join(sorted_pubs(x), pub_item, ctx), class = "entries"),
        class = "group")
  }
  books <- function(soft, key) {
    x <- Filter(function(b) isTRUE(b$software) == soft, ctx$data$books)
    tag("section", tag("h2", L(key)),
        tag("ul", join(x, book_item, ctx), class = "entries"),
        class = "group")
  }
  paste0(
    tag("h1", L("publications")),
    sprintf("<input type=\"search\" id=\"filter\" placeholder=\"%s\" %s>",
            L("filter"), sprintf("aria-label=\"%s\"", L("filter"))),
    sprintf("<p id=\"no-match\" hidden>%s</p>", L("no_match")),
    join(c("published", "in_press", "accepted"), group),
    books(FALSE, "books"),
    join(c("review", "preparation"), group),
    books(TRUE, "software")
  )
}

page_presentations <- function(ctx) {
  item <- function(p) {
    title <- esc(p$title)
    if (!is.null(p$url)) title <- a(p$url, title, ctx$root)
    tag("li", tag("span", p$year, class = "when"),
        tag("div", tag("p", title, class = "title"),
            tag("p", author_line(strsplit(p$authors, ", ")[[1]])),
            if (nzchar(p$event)) tag("p", esc(p$event), class = "meta")))
  }
  group <- function(kind) {
    x <- Filter(function(p) p$kind == kind, ctx$data$presentations)
    x <- x[order(-vapply(x, function(p) as.numeric(p$year), 0))]
    tag("section", tag("h2", ctx$label(kind)),
        scroll_box(ctx$label(kind), tag("ul", join(x, item), class = "dated")))
  }
  paste0(tag("h1", ctx$label("presentations")),
         join(c("talk", "poster"), group))
}

file_list <- function(items, ctx) {
  item <- function(it) {
    links <- map_chr(it$links, function(l) {
      a(l$url, esc(pick(l$label, ctx$lang)), ctx$root)
    })
    tag("li", tag("span", esc(pick(it$title, ctx$lang))),
        tag("span", paste(links, collapse = " "), class = "actions"))
  }
  tag("ul", join(items, item), class = "files")
}

page_teaching <- function(ctx) {
  course <- function(k) {
    links <- map_chr(k$links, function(l) {
      a(l$url, esc(pick(l$label, ctx$lang)), ctx$root)
    })
    tag("section", tag("h2", esc(pick(k$title, ctx$lang))),
        tag("p", paste(c(esc(pick(k$meta, ctx$lang)), links),
                       collapse = ". "), class = "meta"),
        file_list(k$items, ctx))
  }
  paste0(tag("h1", ctx$label("teaching")),
         join(ctx$data$teaching$courses, course))
}

page_materials <- function(ctx) {
  group <- function(g) {
    title <- esc(pick(g$title, ctx$lang))
    tag("details", tag("summary", title), file_list(g$items, ctx))
  }
  area <- function(x) {
    tag("section", tag("h2", esc(pick(x$area, ctx$lang))),
        join(x$groups, group))
  }
  paste0(tag("h1", ctx$label("materials")), join(ctx$data$materials, area))
}

page_news <- function(ctx) {
  paste0(tag("h1", ctx$label("news")), news_list(ctx$data$news, ctx))
}

page_cv <- function(ctx) {
  keys <- c("education", "appointments", "awards", "training", "advising",
            "service", "events")
  part <- function(k) {
    body <- cv_rows(ctx$data$cv[[k]], ctx)
    if (k == "events") body <- scroll_box(ctx$label(k), body)
    tag("section", tag("h2", ctx$label(k)), body)
  }
  skills <- map_chr(ctx$data$cv$skills, function(x) tag("li", esc(x)))
  paste0(
    tag("h1", ctx$label("cv")),
    tag("p", a(ctx$data$site$cv_file, ctx$label("download_cv"), ctx$root)),
    join(keys, part),
    tag("section", tag("h2", ctx$label("skills")),
        tag("ul", paste(skills, collapse = ""), class = "plain"))
  )
}

page_contact <- function(ctx) {
  s <- ctx$data$site
  mail <- map_chr(s$emails, function(e) tag("li", a(paste0("mailto:", e), e)))
  prof <- map_chr(s$links, function(l) tag("li", a(l$url, esc(l$label))))
  paste0(
    tag("h1", ctx$label("contact")),
    tag("section", tag("h2", ctx$label("email")),
        tag("ul", paste(mail, collapse = ""), class = "plain"),
        tag("p", esc(pick(s$affiliation, ctx$lang)), ". ",
            esc(current_place(ctx)), ".")),
    tag("section", tag("h2", ctx$label("opportunities")),
        join(pick(s$availability, ctx$lang), function(p) tag("p", esc(p)))),
    tag("section", tag("h2", ctx$label("profiles")),
        tag("ul", paste(prof, collapse = ""), class = "plain"))
  )
}
