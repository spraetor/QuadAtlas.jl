# Quadrilateral Rules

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
[symmetry orbits](../orbits.md#Quadrilateral).

| Degree | Points | Accuracy | Quality | Weights | Margin | E | Symmetric | Family | Orbits | First publication | Found in |
| ---: | ---: | ---: | :---: | :---: | ---: | ---: | :---: | :--- | :--- | :--- | :--- |
| 1 | 1 | `0` | PI | 1.0e+00 … 1.0e+00 | 1.0e+00 | 1.00 | yes |  | 1 zero2 | [WV15](@cite) | [WV15](@cite) (published) |
| 3 | 4 | `6.2e-65` | PI | 2.5e-01 … 2.5e-01 | 4.2e-01 | 0.83 | yes |  | 1 d4_aa | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.6e-34) |
| 5 | 8 | `1.1e-64` | PI | 4.6e-02 … 2.0e-01 | 1.2e-01 | 0.88 | yes |  | 1 d4_a0, 1 d4_aa | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 1.4e-34) |
| 7 | 12 | `1.9e-64` | PI | 5.9e-02 … 1.3e-01 | 7.4e-02 | 1.00 | yes |  | 1 d4_a0, 2 d4_aa | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.8e-34) |
| 9 | 20 | `9.9e-65` | PI | 1.1e-02 … 1.1e-01 | 6.0e-02 | 0.92 | yes |  | 1 d4_a0, 2 d4_aa, 1 d4_ab | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.2e-34) |
| 10 | 22 | `1.8e-64` | PI | 8.3e-03 … 1.0e-01 | 1.5e-02 | 1.00 | no |  | 22 plain | [Tay08](@cite) | [Tay08](@cite) (refined from 17 digits, largest change 7.4e-16) |
| 11 | 28 | `2.9e-64` | PI | 1.1e-02 … 6.9e-02 | 4.8e-02 | 0.93 | yes |  | 1 d4_a0, 2 d4_aa, 2 d4_ab | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.9e-34) |
| 12 | 31 | `3.0e-64` | PI | 5.4e-03 … 6.8e-02 | 3.7e-03 | 0.98 | no |  | 31 plain | [Tay08](@cite) | [Tay08](@cite) (refined from 17 digits, largest change 3.3e-16) |
| 13 | 37 | `3.8e-64` | PI | 8.4e-03 … 7.5e-02 | 1.7e-02 | 0.95 | yes |  | 1 zero2, 2 d4_a0, 3 d4_aa, 2 d4_ab | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.8e-34) |
| 15 | 48 | `2.7e-64` | PI | 1.5e-03 … 4.5e-02 | 1.9e-02 | 0.94 | yes |  | 2 d4_a0, 2 d4_aa, 4 d4_ab | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.8e-34) |
| 17 | 60 | `4.0e-64` | PI | 1.9e-03 … 3.6e-02 | 1.3e-02 | 0.95 | yes |  | 2 d4_a0, 5 d4_aa, 4 d4_ab | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.8e-34) |
| 19 | 72 | `2.9e-64` | PI | 4.0e-04 … 3.5e-02 | 7.8e-03 | 0.97 | yes |  | 3 d4_a0, 3 d4_aa, 6 d4_ab | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.4e-34) |
| 21 | 85 | `4.5e-64` | PI | 1.9e-03 … 3.4e-02 | 9.5e-03 | 0.99 | yes |  | 1 zero2, 2 d4_a0, 5 d4_aa, 7 d4_ab | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.7e-34) |
