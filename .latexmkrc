##
## .latexmkrc — Build configuration for The Tome of Programming Language Development
##
## Usage:
##   latexmk                    # default build (LuaLaTeX)
##   latexmk -pdfxe             # XeLaTeX build
##   latexmk -pdf               # pdfLaTeX build (if fonts allow)
##   latexmk -c                 # clean auxiliary files
##   latexmk -C                 # clean all generated files
##   latexmk -pvc               # continuous preview mode
##

## Keep PDFs and auxiliary files together; an empty aux dir follows the output dir.
$out_dir = 'build';
$aux_dir = '';

## Primary engine: LuaLaTeX (best font support, microtype, etc.)
$lualatex = 'lualatex %O -interaction=nonstopmode -halt-on-error -file-line-error -no-shell-escape %S';
$pdflatex = 'pdflatex %O -interaction=nonstopmode -halt-on-error -file-line-error -no-shell-escape %S';
$xelatex  = 'xelatex %O -interaction=nonstopmode -halt-on-error -file-line-error -no-shell-escape %S';

## Default to LuaLaTeX
$pdf_mode = 4;  # 4 = LuaLaTeX

## Biber writes the bibliography and its log alongside the .bcf.
$biber = 'biber %O %S';

## Index processing (xindy for Unicode-aware sorting)
$makeindex = 'xindy -M texindy -I xelatex -C utf8 %O -t %B.ilg -o %D %S';

## Ensure all dependencies are tracked
@default_files = ('the-tome-of-langdev.ltx');

## Additional generated files to track
@generated_exts = (@generated_exts, 'synctex.gz', 'synctex', 'run.xml', 'bbl', 'bcf', 'idx', 'ind', 'out', 'blg', 'ilg', 'fdb_latexmk', 'fls', 'aux', 'lof', 'lot', 'toc');

## Clean-up patterns
$clean_ext = 'synctex.gz synctex run.xml bbl bcf idx ind out blg ilg fdb_latexmk fls aux lof lot toc acn acr glg glo gls';
$clean_ext .= ' alg loe nav snm vrb';

## Full clean includes PDF
$clean_full_ext = 'pdf';

## Number of passes for bibliography + index
$max_repeat = 5;

## Watch support for continuous preview
$preview_mode = 0;

## Error handling
$silent_log_error = 0;

## Print summary
$print_result = 1;
