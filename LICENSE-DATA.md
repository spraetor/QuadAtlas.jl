# License of the quadrature rule data

The code of QuadAtlas.jl is available under the
[MIT License](LICENSE). This file explains the terms of the rule data.

The terms of every file are stated in machine-readable form, following the
[REUSE specification](https://reuse.software): in the header of the file or in
[`REUSE.toml`](REUSE.toml). The license texts are in [`LICENSES/`](LICENSES).

## Rights of the project

The rule files in `rules/compact` contain quadrature rules from the literature in a
uniform format. The published coefficients may have been converted to another reference
element, grouped into symmetry orbits, or refined to higher precision.

The directory `rules/published` contains the same rules with the numbers of their sources before the
refinement, in the same format. The terms below hold for both directories.

It is being clarified who holds the project's own rights in the rule data and in their
compilation, and under which terms they will be available. A dedication to the public
domain with CC0 1.0 is intended, but this is not a dedication yet. The files are marked
with `LicenseRef-DataTermsPending`. The MIT License of this project covers only the code.

Rights that others may hold in the publications, supplements or software from which the
coefficients were taken are a separate question, see below.

## Sources

The file [`rules/sources.yml`](rules/sources.yml) describes for each source which material was used, its terms, and why the project
uses it. The script `rules/sources.jl` compares it with the rule files, this page and `REUSE.toml`.

| Source | Rules | Origin of the coefficients | Terms of the origin | Marked as |
|---|---|---|---|---|
| `Dun85a`, `Dun85b`, `Gat88`, `Gun75`, `Hil77`, `LJ75`, `PH75b`, `TWB05`, `Tay08`, `WB86`, `WX03`, `XG10`, `ZCL09` | 98 | Tables of the article | – | `LicenseRef-DataTermsPending` |
| `WV15` | 65 | [Article](https://doi.org/10.1016/j.camwa.2015.03.017) and its supplement | CC BY 4.0 | `CC-BY-4.0 AND LicenseRef-DataTermsPending` |
| `WHZ26` | 124 | [Repository](https://github.com/OptimalDesignLab/SummationByParts.jl) named in the [article](https://doi.org/10.1016/j.cam.2025.116782) | MIT | `MIT AND LicenseRef-DataTermsPending` |
| `DW26` | 122 | [Repository](https://github.com/mdiallo-fula/SymmetricPositiveInteriorCubatures.jl) named in the [article](https://arxiv.org/abs/2601.14488) | MIT | `MIT AND LicenseRef-DataTermsPending` |

- **`CC-BY-4.0`**: credit F. D. Witherden and P. E. Vincent if you share these rules.
- **`MIT`** for the rules of `WHZ26` and `DW26`: include their copyright notices and the license texts below if you share these rule files. The generated files name the publication of
  each rule.
- Generated code combines rules from several sources. The comment above each rule names
  its source, and the terms of that source apply to the rule.

### License of the rules of `WHZ26`

> Copyright (c) 2015: Jason Hicken.
>
> Permission is hereby granted, free of charge, to any person obtaining
> a copy of this software and associated documentation files (the
> "Software"), to deal in the Software without restriction, including
> without limitation the rights to use, copy, modify, merge, publish,
> distribute, sublicense, and/or sell copies of the Software, and to
> permit persons to whom the Software is furnished to do so, subject to
> the following conditions:
>
> The above copyright notice and this permission notice shall be
> included in all copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
> EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
> MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
> IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
> CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
> TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
> SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

### License of the rules of `DW26`

> Copyright (c) 2025 Moustapha Diallo
>
> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.


## Rules under review

No terms of reuse were found for the coefficients of these sources. Their rules are not part of
this version of the repository until the review is finished:

| Source | Rules | Origin of the coefficients |
|---|---|---|
| `CCGV22`, `JS21`, `LL24` | 611 | Supplement of the article |
| `Pap15`, `Pap16` | 46 | Ancillary files of the arXiv preprint |

The review is not a statement that rights of others exist, and not
one that they do not exist, and it gives no permission on behalf of others.

## Citation

If you use these rules in scientific work, please cite the original publication of the
rule (see `rules/credits.yml`) and the source of its coefficients (`reference`). The keys
refer to [`references.bib`](references.bib). To cite the database itself, use
[`CITATION.bib`](CITATION.bib) and state the version.

## Adding rules

- Prefer the original publication to a collection of rules, and take the values from its
  tables, or compute them independently.
- Run `rules/duplicates.jl`. If the rule is already in the database, add its first publication to `rules/credits.yml`.
- Do not add papers, supplements or other files of a source to the repository, unless
  their license permits it. Keep them in the ignored directory `rules/data/`, together with
  the scripts that convert them.
- Do not import a whole collection before its license, its origin and possible database
  rights are clear.
- Add the numbers of the source to `rules/published`, and the refined rule with the same name to `rules/compact`.
  Run `rules/compare_published.jl`.
- First add an entry for the source to `rules/sources.yml`. Only sources with the decision `allowed` or `allowed-with-conditions` can be added.
- Add the source to `REUSE.toml` and to the table above, and run `rules/sources.jl`. Do not add rules if you do
  not find any terms for their source. A public download is not a license.
- Contributions of rule data are only possible when the terms of the project are clarified.
