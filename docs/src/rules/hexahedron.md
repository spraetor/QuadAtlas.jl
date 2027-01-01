# Hexahedron Rules

Quality markers:
- `P`: positive weights
- `N`: some negative weights
- `I`: all quadrature points are strictly inside the reference element
- `B`: some quadrature points lie on the boundary
- `O`: some quadrature points lie outside the reference element

[Back to Database Overview](index.md)

Each row is one rule. Files with the same points and weights, up to a symmetry of the domain, are the same rule.
*First publication* is the oldest publication with this rule that we know, see
[Credits](../format.md#Credits). *Found in* lists the publications in the database that contain the rule, with the
[status](../format.md#Status) of the file.

The column *Accuracy* contains the error of the rule, see [File format](../format.md#Verification). If there are
several files, it is the smallest one.
*Weights* are the smallest and the largest weight, divided by the volume of the domain. *Margin* is
the distance of the points to the boundary, see [`boundaryMargin`](@ref), and *E* the
[`efficiency`](@ref). *Symmetric* tells whether the rule is fully symmetric, see
[`isFullySymmetric`](@ref).
The column *Orbits* contains the number of orbits of each kind, see
[symmetry orbits](../orbits.md#Hexahedron).

| Degree | Points | Accuracy | Quality | Weights | Margin | E | Symmetric | Family | Orbits | First publication | Found in |
| ---: | ---: | ---: | :---: | :---: | ---: | ---: | :---: | :--- | :--- | :--- | :--- |
| 1 | 1 | `0` | PI | 1.0e+00 … 1.0e+00 | 1.0e+00 | 1.00 | yes |  | 1 zero3 | [WV15](@cite) | [WV15](@cite) (published) |
| 3 | 6 | `2.0e-64` | PB | 1.7e-01 … 1.7e-01 | 0 | 0.83 | yes |  | 1 symm_r00 | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.2e-34) |
| 5 | 13 | `1.5e-64` | PI | 5.9e-02 … 2.1e-01 | 8.8e-02 | 1.08 | no |  | 1 zero3, 12 plain | [XG10](@cite) | [XG10](@cite) (corrected, misprint in the source: the weight of the points (0.8786..., -0.0478..., 0.7016...) and its negative is printed as 1.3916991226476483 for the volume 8, correct is 0.4920399434977597; refined from 16 digits, largest change 8.8e-17) |
| 5 | 14 | `2.4e-64` | PI | 4.2e-02 … 1.1e-01 | 2.0e-01 | 1.00 | yes |  | 1 symm_r00, 1 symm_rrr | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.3e-34) |
| 7 | 34 | `1.5e-64` | PI | 1.9e-02 … 5.7e-02 | 1.2e-02 | 0.88 | yes |  | 1 symm_r00, 2 symm_rrr, 1 symm_rr0 | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 5.4e-34) |
| 9 | 58 | `2.3e-64` | PI | 6.3e-03 … 5.4e-02 | 6.1e-02 | 0.95 | yes |  | 1 symm_r00, 2 symm_rrr, 1 symm_rr0, 1 symm_rrs | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 3.6e-34) |
| 11 | 90 | `1.7e-64` | PI | 2.8e-03 … 2.7e-02 | 3.5e-02 | 1.01 | yes |  | 1 symm_r00, 3 symm_rrr, 1 symm_rr0, 2 symm_rrs | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 5.0e-34) |
