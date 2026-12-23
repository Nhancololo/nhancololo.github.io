# Site académico

O conteúdo está em `data/` (texto simples). O código em `R/` gera o site em
inglês (`/`) e português (`/pt/`). Não há Quarto nem relatórios a correr de
novo.

## Actualizar

| Quero mudar | Ficheiro |
|---|---|
| Biografia, cargo, contactos, disponibilidade | `data/site.yml` |
| Cidades do mapa | `data/places.yml` |
| Notícias | `data/news.yml` |
| Artigos, livros e software | `data/publications.yml`, `data/books.yml` |
| Comunicações e posters | `data/presentations.yml` |
| Aulas e listas | `data/teaching.yml` |
| Outros materiais | `data/materials.yml` |
| Formação, prémios, experiência | `data/cv.yml` |

**Sem computador:** abra o ficheiro no github.com, carregue no lápis, altere e
grave ("Commit changes"). O site é reconstruído e publicado sozinho em poucos
minutos, incluindo o CV em PDF.

**No R**, dentro da pasta do projecto:

```r
source("R/build.R")
add_publication("10.1007/s00477-026-03423-8")  # dados vêm do Crossref
add_news("English text.", "Texto em português.", url = "https://...")
move_to("sao-paulo")        # localização actual (id em places.yml)
build()                     # tudo
build("news")               # só as páginas que mostram notícias
build("publications")       # publicações, início e CV em PDF
```

Depois de `add_publication`, confirme o título e os autores no ficheiro. Se o
artigo já lá estiver (por exemplo "no prelo"), apague a entrada antiga.

Um ficheiro novo (PDF, HTML) vai para `static/`, por exemplo
`static/MLG/L3.pdf`, e ganha uma linha em `materials.yml`. Se a linha apontar
para um ficheiro que não existe, a construção pára e diz qual é.

Nos ficheiros `.yml` respeite os espaços no início das linhas. Um texto com
`:` ou `,` dentro de `{ }` precisa de aspas.

## Pré-visualizar

```r
install.packages(c("yaml", "jsonlite", "tinytex", "servr"))
source("R/build.R"); build(); servr::httd("_site")
```

O PDF do CV precisa de LaTeX (`tinytex::install_tinytex()`).

## Publicar pela primeira vez

1. Guarde uma cópia do site actual. No github.com, no repositório
   `nhancololo.github.io`, crie os ramos `backup-main` (a partir de `main`) e
   `backup-site` (a partir de `gh-pages`).
2. Clone o repositório, apague o conteúdo do ramo `main` (não a pasta `.git`)
   e copie para lá o conteúdo desta pasta.
3. Traga os materiais do site actual: `Rscript tools/import.R`
4. Confira com a pré-visualização.
5. `git add -A`, `git commit`, `git push`.
6. Em Settings > Actions > General, "Workflow permissions" deve estar em
   "Read and write". Em Settings > Pages, a origem continua a ser o ramo
   `gh-pages`.

A publicação substitui o ramo `gh-pages` inteiro. Ficam de fora os dois
históricos académicos (`transcript_usp_phd.pdf` e `transcript_wqu.pdf`), que
hoje estão acessíveis a qualquer pessoa. Os ramos de cópia continuam a
contê-los num repositório público, por isso apague-os depois de confirmar o
site novo (e guarde os PDF fora do repositório).

## Contar visitantes por país

O código `alex-monito-nhancololo` já está em `data/site.yml`. O livro usa o
mesmo código (ficheiro `contador.html` do projecto do livro).

Para não se contar a si próprio, abra uma vez, em cada navegador e aparelho
seu, os dois endereços:

- `https://nhancololo.github.io/#toggle-goatcounter`
- `https://introducao-a-estatistica-espacial.netlify.app/#toggle-goatcounter`

### Totais públicos no site e no livro

O rodapé mostra o número de visitas e de países, com a lista por país. Aparece
só depois destes passos:

1. No GoatCounter, menu do seu utilizador, `API`: crie uma chave só com a
   permissão de ler estatísticas.
2. No GitHub, no repositório do site: `Settings`, `Secrets and variables`,
   `Actions`, `New repository secret`, com o nome `GOATCOUNTER_TOKEN`. Cole a
   chave só ali; não a ponha em nenhum ficheiro.
3. No separador `Actions`, abra `visits` e carregue em `Run workflow`.

Os números são actualizados de 15 em 15 minutos (o GitHub pode atrasar) e a
página aberta volta a lê-los a cada minuto. Se o repositório ficar 60 dias sem
actividade, o GitHub suspende a actualização até a reactivar em `Actions`.
O livro usa `assets/visits.js` do site, por isso publique primeiro o site.

## Fotografia

Por omissão vem do seu perfil do GitHub. Para usar outra, grave-a em
`static/assets/photo.jpg` e ponha `photo: assets/photo.jpg` em `site.yml`.
