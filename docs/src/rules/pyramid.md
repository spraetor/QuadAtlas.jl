# Pyramid Rules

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
[symmetry orbits](../orbits.md#Pyramid).

| Degree | Points | Accuracy | Quality | Weights | Margin | E | Symmetric | Status | Family | Orbits | Original | Reference |
| ---: | ---: | ---: | :---: | :---: | ---: | ---: | :---: | :--- | :--- | :--- | :--- | :--- |
| 1 | 1 | `1.2e-33` | PI | 1.0e+00 … 1.0e+00 | 5.0e-01 | 1.00 | – | published |  | 1 zero2_z |  | [WV15](@cite) |
| 2 | 5 | `1.5e-33` | PI | 1.9e-01 … 2.3e-01 | 1.4e-01 | 0.50 | – | published |  | 1 zero2_z, 1 d4_a0_z |  | [WV15](@cite) |
| 3 | 6 | `1.5e-33` | PI | 1.1e-01 … 2.5e-01 | 1.1e-08 | 0.83 | – | published |  | 2 zero2_z, 1 d4_aa_z |  | [WV15](@cite) |
| 4 | 10 | `2.2e-33` | PI | 6.4e-02 … 2.1e-01 | 2.7e-02 | 0.88 | – | published |  | 2 zero2_z, 1 d4_a0_z, 1 d4_aa_z |  | [WV15](@cite) |
| 5 | 15 | `1.9e-33` | PI | 4.0e-02 … 1.7e-01 | 1.3e-08 | 0.93 | – | published |  | 3 zero2_z, 1 d4_a0_z, 2 d4_aa_z |  | [WV15](@cite) |
| 6 | 24 | `2.3e-33` | PB | 4.3e-03 … 1.2e-01 | 0 | 0.88 | – | published |  | 4 zero2_z, 2 d4_a0_z, 3 d4_aa_z |  | [WV15](@cite) |
| 7 | 31 | `2.7e-33` | PI | 1.3e-02 … 1.0e-01 | 1.8e-10 | 0.97 | – | published |  | 3 zero2_z, 2 d4_a0_z, 5 d4_aa_z |  | [WV15](@cite) |
| 8 | 47 | `4.8e-33` | PI | 2.6e-03 … 8.7e-02 | 1.5e-08 | 0.88 | – | published |  | 3 zero2_z, 3 d4_a0_z, 6 d4_aa_z, 1 d4_ab_z |  | [WV15](@cite) |
| 9 | 62 | `4.6e-33` | PI | 2.1e-03 … 3.7e-02 | 8.5e-09 | 0.89 | – | published |  | 2 zero2_z, 4 d4_a0_z, 9 d4_aa_z, 1 d4_ab_z |  | [WV15](@cite) |
| 10 | 83 | `5.0e-33` | PI | 2.4e-03 … 4.7e-02 | 1.4e-02 | 0.86 | – | published |  | 3 zero2_z, 3 d4_a0_z, 9 d4_aa_z, 4 d4_ab_z |  | [WV15](@cite) |
