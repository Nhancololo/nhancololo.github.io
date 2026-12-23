# Run once: copies the course materials from the published site to static/
repo <- "https://github.com/Nhancololo/nhancololo.github.io"
keep <- c("AdvancedStatistics", "Bayesian", "MLG", "MLStatistics",
          "MonitoriaCienciadeDados", "Monitoriaintrod_analise_de_dados",
          "FinancialEngehering", "Slides", "Figures", "lattice_data.html",
          "lattice_data_files", "site_libs")
old <- file.path(tempdir(), "old-site")
status <- system2("git", c("clone", "--depth", "1", "--branch", "gh-pages",
                           repo, shQuote(old)))
if (status != 0) stop("git clone failed")
dir.create("static", showWarnings = FALSE)
for (item in keep) {
  ok <- file.copy(file.path(old, item), "static", recursive = TRUE)
  message(if (ok) "copied " else "NOT FOUND ", item)
}
