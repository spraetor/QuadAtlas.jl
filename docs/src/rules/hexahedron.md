# Hexahedron Rules

Quality markers:
- `P`: positive weights
- `N`: some negative weights
- `I`: all quadrature points are strictly inside the reference element
- `B`: some quadrature points lie on the boundary
- `O`: some quadrature points lie outside the reference element

[Back to Database Overview](index.md)

The column *Accuracy* contains the error of the rule, see [File format](../format.md#Verification).
*Weights* are the smallest and the largest weight, divided by the volume of the domain. *Margin* is
the distance of the points to the boundary, see [`boundaryMargin`](@ref), and *E* the
[`efficiency`](@ref). *Symmetric* tells whether the rule is fully symmetric, see
[`isFullySymmetric`](@ref).
The column *Orbits* contains the number of orbits of each kind, see
[symmetry orbits](../orbits.md#Hexahedron).

| Degree | Points | Accuracy | Quality | Weights | Margin | E | Symmetric | Status | Family | Orbits | Original | Reference |
| ---: | ---: | ---: | :---: | :---: | ---: | ---: | :---: | :--- | :--- | :--- | :--- | :--- |
| 1 | 1 | `0` | PI | 1.0e+00 … 1.0e+00 | 1.0e+00 | 1.00 | yes | published |  | 1 zero3 |  | [WV15](@cite) |
| 3 | 6 | `2.5e-33` | PB | 1.7e-01 … 1.7e-01 | 0 | 0.83 | yes | published |  | 1 symm_r00 |  | [WV15](@cite) |
| 5 | 13 | `2.0e-01` | PI | 4.4e-02 … 1.7e-01 | 8.8e-02 | 1.08 | no | broken |  | 1 zero3, 12 plain |  | [XG10](@cite) (the published points do not give a rule of degree 5; the published weights do not sum up to the volume and are replaced by computed ones) |
| 5 | 14 | `1.8e-33` | PI | 4.2e-02 … 1.1e-01 | 2.0e-01 | 1.00 | yes | published |  | 1 symm_r00, 1 symm_rrr |  | [WV15](@cite) |
| 7 | 34 | `1.7e-33` | PI | 1.9e-02 … 5.7e-02 | 1.2e-02 | 0.88 | yes | published |  | 1 symm_r00, 2 symm_rrr, 1 symm_rr0 |  | [WV15](@cite) |
| 9 | 58 | `1.4e-33` | PI | 6.3e-03 … 5.4e-02 | 6.1e-02 | 0.95 | yes | published |  | 1 symm_r00, 2 symm_rrr, 1 symm_rr0, 1 symm_rrs |  | [WV15](@cite) |
| 11 | 90 | `2.7e-33` | PI | 2.8e-03 … 2.7e-02 | 3.5e-02 | 1.01 | yes | published |  | 1 symm_r00, 3 symm_rrr, 1 symm_rr0, 2 symm_rrs |  | [WV15](@cite) |
