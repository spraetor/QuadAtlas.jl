# Tetrahedron Rules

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
[symmetry orbits](../orbits.md#Tetrahedron).

| Degree | Points | Accuracy | Quality | Weights | Margin | E | Symmetric | Status | Family | Orbits | Original | Reference |
| ---: | ---: | ---: | :---: | :---: | ---: | ---: | :---: | :--- | :--- | :--- | :--- | :--- |
| 1 | 1 | `0` | PI | 1.0e+00 … 1.0e+00 | 2.5e-01 | 1.00 | yes | published |  | 1 s4 | [Str71](@cite) | [WV15](@cite) |
| 2 | 4 | `4.5e-64` | PI | 2.5e-01 … 2.5e-01 | 1.4e-01 | 0.62 | yes | refined |  | 1 s31 | [Str71](@cite) | [WV15](@cite) (refined from 33 digits, largest change 1.9e-34) |
| 3 | 8 | `6.3e-65` | PI | 1.1e-01 … 1.4e-01 | 1.6e-02 | 0.62 | yes | refined |  | 2 s31 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 5 | 14 | `9.4e-65` | PI | 4.3e-02 … 1.1e-01 | 4.6e-02 | 1.00 | yes | refined |  | 2 s31, 1 s22 |  | [WV15](@cite) (refined in 256-bit BigFloat) |
| 6 | 24 | `2.1e-65` | PI | 1.0e-02 … 5.5e-02 | 3.3e-02 | 0.88 | yes | refined |  | 3 s31, 1 s211 |  | [WV15](@cite) (refined in 256-bit BigFloat) |
| 7 | 35 | `6.3e-65` | PI | 8.1e-03 … 9.5e-02 | 2.1e-02 | 0.86 | yes | refined |  | 1 s4, 1 s31, 1 s22, 2 s211 |  | [WV15](@cite) (refined in 256-bit BigFloat) |
| 8 | 46 | `7.6e-64` | PI | 7.2e-03 … 5.2e-02 | 7.9e-03 | 0.90 | yes | refined |  | 4 s31, 1 s22, 2 s211 |  | [WV15](@cite) (refined from 33 digits, largest change 4.9e-34) |
| 8 | 46 | `9.2e-64` | PI | 6.4e-03 … 5.5e-02 | 1.0e-02 | 0.90 | yes | refined |  | 4 s31, 1 s22, 2 s211 |  | [ZCL09](@cite) (refined from 33 digits, largest change 4.3e-35) |
| 9 | 59 | `3.9e-65` | PI | 6.4e-05 … 5.8e-02 | 6.2e-10 | 0.93 | yes | refined |  | 1 s4, 4 s31, 1 s22, 3 s211 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 10 | 81 | `5.4e-64` | PI | 3.6e-04 … 4.7e-02 | 6.1e-03 | 0.88 | yes | refined |  | 1 s4, 2 s31, 6 s211 |  | [WV15](@cite) (refined from 33 digits, largest change 3.7e-33) |
| 14 | 236 | `9.2e-64` | PI | 3.9e-04 … 2.0e-02 | 3.6e-03 | 0.72 | yes | refined |  | 5 s31, 4 s211, 7 s1111 |  | [ZCL09](@cite) (refined from 33 digits, largest change 5.0e-35) |
