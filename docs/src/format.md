```@meta
CurrentModule = QuadAtlas
```

# File format

Each file in `rules/compact` contains one quadrature rule in YAML. This page describes version 2 of the
format. The same rules are given as a JSON schema in `rules/schema/v2.schema.json`. A variant of the format for
[all points of a rule](@ref "Files with all points") is used outside of the database.

For example, the rule with 7 points and degree 5 on the triangle from [WV15](@cite):

```yaml
schema: 2
source:
  reference: 'WV15'
domain: 'triangle'
degree: 5
status: 'refined'
quality: 'PI'
verification:
  basis: 'orthonormal-modal'
  metric: 'max-abs-moment-residual'
  value: '8.1e-64'
note: 'refined from 33 digits, largest change 6.7e-34'
digits: 64
orbit_basis: 'FEQR-v1'
weight_convention: 'unit-measure'
orbits:
  - kind: 's3'
    weight: '2.25e-01'
  - kind: 's21'
    parameters: ['1.012865073234563388009873619151238280555751568908766273053536302e-01']
    weight: '1.259391805448271525956839455001813336576392319122570076445103552e-01'
  - kind: 's21'
    parameters: ['4.701420641051150897704412095134476005158534145376948012660749412e-01']
    weight: '1.323941527885061807376493878331519996756941014210763256888229781e-01'
```

The rule has the center of the triangle and two orbits with three points each.

Use [`readRule`](@ref) and [`writeRule`](@ref) to read and write rule files, and
[`validateRule`](@ref) or the script `rules/validate.jl` to check them.

## Fields

The fields are written in this order. Unknown fields are errors.

| Field | Type | Required | Meaning |
|:---|:---|:---|:---|
| `schema` | integer | yes | version of the format, always `2` |
| `source` | mapping | yes | where the rule comes from, see [Source](@ref) |
| `domain` | string | yes | `point`, `line`, `triangle`, `quadrilateral`, `tetrahedron`, `hexahedron`, `prism` or `pyramid` |
| `degree` | integer | yes | the rule is exact for all polynomials up to this total degree |
| `family` | list of strings | no | see [Family](@ref) |
| `status` | string | yes | see [Status](@ref) |
| `quality` | string | yes | signs of the weights and position of the points, see [Quality](@ref) |
| `verification` | mapping | yes | the accuracy of the rule, see [Verification](@ref) |
| `note` | string in one line | if the status is `corrected` or `broken` | free text |
| `digits` | integer | yes | number of significant digits, see [Numbers](@ref) |
| `orbit_basis` | string | yes | the catalog that defines the orbits, always `FEQR-v1` |
| `weight_convention` | string | yes | the scaling of the weights, always `unit-measure` |
| `orbits` | list of mappings | yes | see [Orbits](@ref) |

## Orbits

Each entry of `orbits` is one symmetry orbit:

| Field | Type | Required | Meaning |
|:---|:---|:---|:---|
| `kind` | string | yes | name of the orbit in the catalog, see [Symmetry orbits](@ref) |
| `parameters` | list of numbers | if the kind has parameters | the parameters of the orbit, in the order of the catalog |
| `weight` | number | for all orbits or for none | the weight of each point of the orbit |

The catalog defines the coordinates, so the file does not contain a reference element. The orbits
are in the order of the catalog. Orbits of the same kind can be in any order, which is kept when a
file is read and written.

Parameters for points outside of the domain are allowed, since there are such rules.

The weights are relative to the volume of the domain: the weights of all points sum up to one, see
[`UnitMeasureWeights`](@ref). To get the weights for a reference element, multiply them with its
volume. If the orbits have no weights, the weights are computed from the points.

A rule without symmetry has one orbit of the kind `plain` for each point. On the triangle, this kind
has two parameters, the first two barycentric coordinates.

## Numbers

The numbers in `parameters`, `weight` and `value` are strings, because YAML readers would round them
to double precision. They have the form `-1.25e-01`: one digit that is not zero, the other
digits without trailing zeros, and an exponent with a sign and at least two digits. Zero is `0`.

The parameters and weights are rounded to `digits` significant digits. This is not their accuracy:
a file can contain more digits than are correct. The accuracy of the rule is in `verification`.

## Source

| Field | Type | Required | Meaning |
|:---|:---|:---|:---|
| `reference` | string | yes | key in `references.bib` of the publication from which the numbers are taken |
| `original` | list of strings | no | keys of the publications in which the rule was first published. Not used in the database, see [Credits](@ref) |
| `locator` | string in one line | no | the place in the reference, for example a table, or the name in a data set |

## Published numbers

Each rule is in two files with the same name:

- `rules/compact/<reference>/<domain>/<name>.yml` is the rule to use. Most rules are refined to 64 digits.
- `rules/published/<reference>/<domain>/<name>.yml` contains the numbers of the source. They are only converted to the coordinates and
  weights of this format. The accuracy is that of the source, and misprints are kept. If a misprint makes the rule wrong, the status is
  `broken` and the note describes it.

Both files have the same orbits in the same order, so their numbers can be compared directly. The script `rules/compare_published.jl`
checks that each rule is the published one: the difference must be explained by the rounding of the printed digits or by
the error of the printed rule. The overview and the generated code only use `rules/compact`.

## Credits

A rule file only says from where its numbers are. The same rule can be in several publications, and the source of a file is often not the
first one. The first known publications are in the file `rules/credits.yml`, with one entry per rule:

```yaml
- rule: 'WV15/triangle/14-42'
  first: ['Dun85b']
  evidence: 'All coordinates are in the table of Dun85b'
```

| Field | Meaning |
|:---|:---|
| `rule` | one file with the rule, as `<reference>/<domain>/<name>`. The credit holds for all files with the same rule |
| `first` | keys of the first publications in `references.bib`. More than one if the rule was found independently |
| `evidence` | how this is known |

Which files contain the same rule is not stored, but computed: a symmetry of the domain must map the points and weights of one
file to those of the other, for any order of the points, with a difference of at most `1e-12`.

The script `rules/duplicates.jl` compares all rules and checks the credits. A rule from several publications must have a credit.
If a rule has no credit, no publication older than its source is known. The field `original` is for files outside of
the database, and the script does not accept it there.

## Source inventory

The file `rules/sources.yml` has one entry for each source of the database. It describes from which material the numbers are taken, and the
decision of the project to use them. This is not a license of the source, see `LICENSE-DATA.md`.

| Field | Required | Meaning |
|:---|:---|:---|
| `key` | yes | key in `references.bib`, and the name of the directory with the rules |
| `rules` | yes | number of rules in the database |
| `kind` | yes | `article`, `supplement`, `ancillary` (files of a preprint) or `repository` |
| `doi`, `url`, `version` | `doi` or `url` | where the material is, and which version was used. The `doi` is that of `references.bib` |
| `locator` | yes | the place of the rules in the material. A rule file can have a more precise `locator` |
| `scope` | yes | which part of the material is used |
| `files`, `sha256` | yes | the local copies of the material, and their checksum. The copies are not published |
| `coefficients` | yes | `source` if the numbers, also as start values of a refinement, are from this source, or `own-computation` |
| `processing` | yes | what was done with the numbers |
| `terms` | yes | SPDX identifier of the license of the material, or `null` if no terms of reuse were found |
| `evidence` | yes | links to the terms |
| `marked_as` | with rules | the license expression of the rule files in `REUSE.toml` |
| `decision` | yes | `allowed`, `allowed-with-conditions`, `pending` or `excluded` |
| `conditions` | with conditions | what must be done if the rules are shared |
| `notice` | with conditions | the text that must be included with the rules. It is written to the generated files with rules of this source |
| `basis`, `reviewer`, `date` | yes | reason of the decision, who decided, and when |
| `exceptions` | no | list of `rule`, `decision` and `basis` for single rules with another decision |

The public database only contains rules that are `allowed` or `allowed-with-conditions`. The script `rules/sources.jl` checks this, and compares the
inventory with the rule files, `REUSE.toml` and `LICENSE-DATA.md`. If the files or the number of rules of a source have changed, the
source must be reviewed again.

## Family

Additional information on the construction or the purpose of a rule:

| Name | Meaning |
|:---|:---|
| `gauss` | called a Gauss rule in the source: few points, all of them inside of the domain |
| `gauss-lobatto` | contains the vertices, and the points on each edge are the points of a Gauss–Lobatto rule |
| `hierarchical-gauss-lobatto` | like `gauss-lobatto`, where the number of interior points is chosen independently of the points on the edges |
| `interpolation` | constructed as interpolation points |
| `mass-lumping` | constructed as the nodes of a finite element with a diagonal mass matrix |
| `analytic` | the source gives the points and weights in closed form, or as roots of polynomials |

## Status

| Name | Meaning |
|:---|:---|
| `published` | the numbers of the source, except for a change of coordinates and rounding. The weights can be computed from the points |
| `refined` | the numbers of the source were improved by solving the moment equations. The rule is the same up to the accuracy of the source |
| `corrected` | an error in the source was corrected. The note describes it |
| `broken` | the rule is not exact up to its degree. The note describes the problem |

A rule is `broken` if and only if the value in `verification` is larger than `1e-8`. This value is rounded
to two digits. Broken rules are not exported.

## Quality

The first letter is `P` if all weights are positive, and `N` otherwise. The second letter is

- `I` if all points are inside of the domain,
- `B` if no point is outside, but at least one is on the boundary,
- `O` if at least one point is outside.

A point with a distance of at most `1e-12` to the boundary is on the boundary. The distance is
measured in the coordinates of the catalog. Without this tolerance, rounded points on the
boundary would often be outside.

Reading a file does not check this field. [`RuleRecord`](@ref) has the quality of the file.
[`getQuality`](@ref) and [`isPI`](@ref) compute it from the points and weights, with the same tolerance for
`Float64` and `BigFloat`, see [`boundaryTolerance`](@ref). [`validateRule`](@ref) compares both.

## Verification

The error of the rule for all polynomials up to its degree, computed from the numbers in the file:

| Field | Meaning |
|:---|:---|
| `basis` | the polynomials, always `orthonormal-modal`, see [`ModalPolySet`](@ref) |
| `metric` | how the errors are measured, always `max-abs-moment-residual`, the metric `:maxabs` of [`quadratureAccuracy`](@ref) |
| `value` | the error, rounded to two digits |

The value is computed with enough precision that its own rounding error does not matter. For exact
rules, only this rounding error remains, and the value is written as `0`. The value does not depend on
the reference element.

## Text format

A file is written in the same way by every writer, so writing a rule without changes gives the
same file:

- UTF-8, lines end with `\n`, two spaces per level, no comments and no empty lines
- all strings are in single quotes, and integers are not. Without quotes, YAML readers can
  take the quality `NO` for a boolean
- the lists `original`, `family` and `parameters` are written in one line, `[..., ...]`
- optional fields without a value are not written

## File names

```text
rules/compact/<reference>/<domain>/<degree>-<points>[-<variant>].yml
```

`<points>` is the number of points of the expanded rule. The variant distinguishes several rules with
the same degree and number of points, and consists of lower case letters, digits and hyphens. All
information in the name, except for the variant, is also in the file.

Rules from [LL24](@cite) always have a variant: `gauss`, `gl-n<n>` or `hgl-n<n>-nh<nh>`, where `n` is
the number of points on each edge, and `nh` determines the number of interior points, `nh*(nh+1)/2`.
The rules `gl` have no interior points. These rules are not part of the public database, see `LICENSE-DATA.md`.

## Files with all points

A rule can also be written with all points and weights, for programs that do not know the orbits.
[`writeRule`](@ref) does this for a [`QuadratureRule`](@ref), and [`readRule`](@ref) reads such files. The
database does not contain them. The JSON schema is `rules/schema/v2-expanded.schema.json`.

All fields up to `digits` are the same as above. The others are:

| Field | Type | Required | Meaning |
|:---|:---|:---|:---|
| `frame` | string | no | the reference element, `DUNE` or, if missing, the one of this package |
| `weight_convention` | string | yes | always `reference-volume`: the weights sum up to the volume of the reference element |
| `points` | list of mappings | yes | `coordinates`, a list with one number for each dimension, and `weight` for each point |

The vertices of the reference elements are:

| Domain | Default | `DUNE` |
|:---|:---|:---|
| line, quadrilateral, hexahedron | ``[-1,1]^d`` | ``[0,1]^d`` |
| triangle, tetrahedron | ``(-1,…,-1)``, and for each axis the point where this coordinate is ``1`` | the origin and the unit vectors |
| prism | the triangle times ``[-1,1]`` | the triangle times ``[0,1]`` |
| pyramid | the square ``[-1,1]^2`` at ``z=-1``, and ``(0,0,1)`` | the square ``[0,1]^2`` at ``z=0``, and ``(0,0,1)`` |

A rule on another reference element must be transformed first, see [`transform`](@ref) and
[`canonical`](@ref).

## Changes of the format

New optional fields, and new names for `family` and `status`, can be added to version 2. Any other
change gets a new version. Changes of the orbit catalog get a new name in `orbit_basis`. The package
can still read files of version 1, but does not write them.

## More examples

A rule that is only symmetric to one axis of the triangle. The points `plain` are on this axis:

```yaml
schema: 2
source:
  reference: 'XG10'
  locator: 'Table 6'
domain: 'triangle'
degree: 10
status: 'refined'
quality: 'PI'
verification:
  basis: 'orthonormal-modal'
  metric: 'max-abs-moment-residual'
  value: '3.2e-65'
note: 'refined in 512-bit BigFloat'
digits: 66
orbit_basis: 'FEQR-v1'
weight_convention: 'unit-measure'
orbits:
  - kind: 'm13'
    parameters: ['1.4241872725499240413672776805405767656616588225213426640291228393e-01', '5.6003495879080918668593101124154861083415896956997961168242634696e-01']
    weight: '5.9824945048877736501248099952614928525960236173815835412832360887e-02'
  - kind: 'm13'
    parameters: ['2.2040370680725756979146288172493787995297635911459379550551742889e-02', '3.0687833601990375292874029885480103756263472414153357867911144289e-02']
    weight: '9.6384843435466612905031956412338739063458277745176664502370460206e-03'
  - kind: 'm13'
    parameters: ['2.6507743961006711868978601997120869082510180887222006768815944979e-02', '8.0855916019152719230699585908010731686744537512345156639055335495e-01']
    weight: '2.4071635994048806721316023996163384929250241933303423926635022252e-02'
  - kind: 'm13'
    parameters: ['1.4511297675278681746925621926591695469701237561224328810596306461e-01', '3.4879276198854842230593891806828376529062004282585541866784315747e-01']
    weight: '6.5440418218255644525278523115984869017001468646941931866669717555e-02'
  - kind: 'm13'
    parameters: ['2.8759744124293401051250106595815660524158030400730180676327770492e-02', '3.6127998357432981272470419776309269743941354988572162524697529387e-01']
    weight: '3.3405756541512566072521914233207340875412641119421073038805782226e-02'
  - kind: 'm13'
    parameters: ['2.8713441561600700167023834660285011415860767855102147231317783306e-02', '5.9668802773198595850227479897333002422083381852145888777065866866e-01']
    weight: '3.3812960413749400783020745622386121972704087890391456994887310471e-02'
  - kind: 'm13'
    parameters: ['1.9613222179269005880158214364939575048582650819882177763914726194e-01', '1.5668364533323194030756267450873627977187901420721888951980721291e-01']
    weight: '6.7122114835023701421632389783409110610514549530525377437669751923e-02'
  - kind: 'm13'
    parameters: ['1.3952335997614619467165772889466432310575132465458816034598315801e-01', '3.1575385964794385265317130783486035491089604378355608259744019969e-02']
    weight: '2.7753021612879023296222147348023232348588685138122176435887084938e-02'
  - kind: 'm13'
    parameters: ['3.9553652386299486948980798747022153787808375435011794673377607752e-02', '1.5741639571032974997959483433726871764314397025405106344512081878e-01']
    weight: '3.4153262644817500114493380788151112248613729969460969585792397705e-02'
  - kind: 'm13'
    parameters: ['3.5635122429834288708182101774766484085521881896219403979806461855e-01', '3.0917036302053103467294411758531687156717474646543887688238024877e-02']
    weight: '3.9120232699328378779999824726780808855999390440610788195936966744e-02'
  - kind: 'plain'
    parameters: ['1.2954576577476158764210437846315948875830656895252844000928335026e-01', '7.4090846845047682471579124307368102248338686209494311998143329948e-01']
    weight: '3.7594926272708440210117342618438013465198427332214571978244794442e-02'
  - kind: 'plain'
    parameters: ['3.1286293417892949532221190655189150794444598107355999214073554577e-02', '9.37427413164214100935557618689621698411110803785288001571852890848e-01']
    weight: '1.2917617770787357737078033177673149269422215435468911723562729494e-02'
  - kind: 'plain'
    parameters: ['3.2639628160975591872668549715489202138284474473829509971800465137e-01', '3.4720743678048816254662900569021595723431051052340980056399069726e-01']
    weight: '8.2593698428921515825198187493318579991648344648771770852169007936e-02'
  - kind: 'plain'
    parameters: ['4.2284348950045597830832417240430557392251702235069857537086151229e-01', '1.5431302099908804338335165519138885215496595529860284925827697542e-01']
    weight: '7.8208092823503847215133946294660690692949295349323346755316586685e-02'
```

A prism. The points of the first orbit are within `1e-12` of the boundary, so the quality is `PB`. The
weights sum up to one: ``2 \cdot 0.16… + 3 \cdot 0.22… = 1``.

```yaml
schema: 2
source:
  reference: 'WV15'
domain: 'prism'
degree: 2
status: 'refined'
quality: 'PB'
verification:
  basis: 'orthonormal-modal'
  metric: 'max-abs-moment-residual'
  value: '2.2e-33'
digits: 34
orbit_basis: 'FEQR-v1'
weight_convention: 'unit-measure'
orbits:
  - kind: 's3_pm'
    parameters: ['9.9999999999999985119303811076522e-01']
    weight: '1.66666666666666716268987296411604e-01'
  - kind: 's21'
    parameters: ['1.29209188101401809962679377007509e-01']
    weight: '2.222222222222221891540084690589305e-01'
```

A rule with points on the boundary, the three vertices:

```yaml
schema: 2
source:
  reference: 'LJ75'
domain: 'triangle'
degree: 2
status: 'published'
quality: 'PB'
verification:
  basis: 'orthonormal-modal'
  metric: 'max-abs-moment-residual'
  value: '2.9e-34'
digits: 33
orbit_basis: 'FEQR-v1'
weight_convention: 'unit-measure'
orbits:
  - kind: 's3'
    weight: '7.5e-01'
  - kind: 's21'
    parameters: ['0']
    weight: '8.33333333333333333333333333333333e-02'
```

A file with all points, on the reference element of DUNE:

```yaml
schema: 2
source:
  reference: 'WV15'
  original: ['LJ75']
domain: 'triangle'
degree: 4
status: 'published'
quality: 'PI'
verification:
  basis: 'orthonormal-modal'
  metric: 'max-abs-moment-residual'
  value: '5e-33'
digits: 33
frame: 'DUNE'
weight_convention: 'reference-volume'
points:
  - coordinates: ['4.45948490915964886318329253883052e-01', '1.08103018168070227363341492233896e-01']
    weight: '1.11690794839005732847503504216562e-01'
  - coordinates: ['1.08103018168070227363341492233896e-01', '4.45948490915964886318329253883052e-01']
    weight: '1.11690794839005732847503504216562e-01'
  - coordinates: ['4.45948490915964886318329253883052e-01', '4.45948490915964886318329253883052e-01']
    weight: '1.11690794839005732847503504216562e-01'
  - coordinates: ['9.15762135097707434595714634022015e-02', '8.16847572980458513080857073195597e-01']
    weight: '5.49758718276609338191631624501055e-02'
  - coordinates: ['8.16847572980458513080857073195597e-01', '9.15762135097707434595714634022015e-02']
    weight: '5.49758718276609338191631624501055e-02'
  - coordinates: ['9.15762135097707434595714634022015e-02', '9.15762135097707434595714634022015e-02']
    weight: '5.49758718276609338191631624501055e-02'
```

The beginning of a broken rule:

```yaml
schema: 2
source:
  reference: 'XG10'
  locator: 'Table 5'
domain: 'hexahedron'
degree: 5
status: 'broken'
quality: 'PI'
verification:
  basis: 'orthonormal-modal'
  metric: 'max-abs-moment-residual'
  value: '2e-01'
note: 'the published points do not give a rule of degree 5; the published weights do not sum up to the volume and are replaced by computed ones'
digits: 35
orbit_basis: 'FEQR-v1'
weight_convention: 'unit-measure'
orbits:
  - kind: 'zero3'
    weight: '1.67511613720831137998365009732775e-01'
  - kind: 'plain'
    parameters: ['8.15416217922541e-01', '7.011590353030981e-01', '-3.318720618376825e-01']
    weight: '9.6119675234230799267216972118869125e-02'
```
