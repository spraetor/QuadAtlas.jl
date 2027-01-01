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
with `LicenseRef-DataTermsPending`. The MIT License covers only the code.

Rights that others may hold in the publications, supplements or software from which the
coefficients were taken are a separate question, see below.

## Sources

The file [`rules/sources.yml`](rules/sources.yml) describes for each source which material was used, its terms, and why the project
uses it. The script `rules/sources.jl` compares it with the rule files, this page and `REUSE.toml`.

| Source | Rules | Origin of the coefficients | Terms of the origin | Marked as |
|---|---|---|---|---|
| `Gat88`, `Gun75`, `Hil77`, `LJ75`, `TWB05`, `Tay08`, `WX03`, `XG10`, `ZCL09` | 59 | Tables of the article | – | `LicenseRef-DataTermsPending` |
| `WV15` | 65 | [Article](https://doi.org/10.1016/j.camwa.2015.03.017) and its supplement | CC BY 4.0 | `CC-BY-4.0 AND LicenseRef-DataTermsPending` |

- **`CC-BY-4.0`**: credit F. D. Witherden and P. E. Vincent if you share these rules.
- Generated code combines rules from several sources. The comment above each rule names
  its source, and the terms of that source apply to the rule.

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
