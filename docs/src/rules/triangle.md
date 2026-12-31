# Triangle Rules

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
[symmetry orbits](../orbits.md#Triangle).

| Degree | Points | Accuracy | Quality | Weights | Margin | E | Symmetric | Status | Family | Orbits | Original | Reference |
| ---: | ---: | ---: | :---: | :---: | ---: | ---: | :---: | :--- | :--- | :--- | :--- | :--- |
| 1 | 1 | `0` | PI | 1.0e+00 … 1.0e+00 | 3.3e-01 | 1.00 | yes | published |  | 1 s3 | [Str71](@cite) | [WV15](@cite) |
| 2 | 3 | `1.0e-33` | PB | 3.3e-01 … 3.3e-01 | 0 | 0.67 | yes | published |  | 1 s21 |  | [LJ75](@cite) |
| 2 | 3 | `3.8e-33` | PI | 3.3e-01 … 3.3e-01 | 1.7e-01 | 0.67 | yes | refined |  | 1 s21 | [Str71](@cite) | [TWB05](@cite) |
| 2 | 3 | `3.8e-33` | PI | 3.3e-01 … 3.3e-01 | 1.7e-01 | 0.67 | yes | published |  | 1 s21 | [Str71](@cite) | [WV15](@cite) |
| 2 | 4 | `2.9e-34` | PB | 8.3e-02 … 7.5e-01 | 0 | 0.50 | yes | published |  | 1 s3, 1 s21 |  | [LJ75](@cite) |
| 3 | 4 | `1.0e-33` | NI | -5.6e-01 … 5.2e-01 | 2.0e-01 | 0.83 | yes | published |  | 1 s3, 1 s21 | [Str71](@cite) | [LJ75](@cite) |
| 4 | 6 | `2.0e-33` | PI | 1.1e-01 … 2.2e-01 | 9.2e-02 | 0.83 | yes | refined |  | 2 s21 |  | [LJ75](@cite) |
| 4 | 6 | `2.0e-33` | PI | 1.1e-01 … 2.2e-01 | 9.2e-02 | 0.83 | yes | published |  | 2 s21 | [LJ75](@cite) | [WV15](@cite) |
| 4 | 6 | `2.0e-65` | PI | 1.1e-01 … 2.2e-01 | 9.2e-02 | 0.83 | yes | refined |  | 2 s21 | [LJ75](@cite) | [TWB05](@cite) (symmetry orbits detected from the published points; refined in 512-bit BigFloat) |
| 4 | 10 | `1.8e-33` | NB | -1.7e-02 … 4.5e-01 | 0 | 0.50 | yes | refined |  | 1 s3, 1 s21, 1 s111 |  | [LJ75](@cite) |
| 5 | 7 | `6.4e-33` | PI | 1.3e-01 … 2.3e-01 | 6.0e-02 | 1.00 | yes | published |  | 1 s3, 2 s21 | [Rad48](@cite) | [WV15](@cite) |
| 5 | 10 | `1.2e-12` | PB | 1.3e-02 … 2.3e-01 | 0 | 0.70 | no | published |  | 10 plain |  | [TWB05](@cite) |
| 6 | 12 | `1.6e-33` | PI | 5.1e-02 … 1.2e-01 | 5.3e-02 | 0.78 | yes | published |  | 2 s21, 1 s111 | [LJ75](@cite) | [WV15](@cite) |
| 7 | 12 | `2.2e-65` | PI | 5.3e-02 … 1.3e-01 | 3.4e-02 | 1.00 | no | refined |  | 4 a3 |  | [Gat88](@cite) (refined in 256-bit BigFloat) |
| 7 | 14 | `3.6e-11` | NO | -2.8e-03 … 1.4e-01 | -6.0e-01 | 0.86 | no | refined |  | 5 m23, 4 plain |  | [Gun75](@cite) |
| 7 | 15 | `4.3e-33` | PI | 1.7e-02 … 1.3e-01 | 3.4e-02 | 0.80 | yes | published |  | 3 s21, 1 s111 |  | [WV15](@cite) |
| 7 | 15 | `9.5e-65` | PI | 5.1e-03 … 1.3e-01 | 1.5e-08 | 0.80 | yes | refined |  | 3 s21, 1 s111 |  | [TWB05](@cite) (symmetry orbits detected from the published points; refined in 512-bit BigFloat) |
| 8 | 16 | `6.3e-33` | PI | 2.7e-02 … 1.4e-01 | 8.4e-03 | 0.94 | yes | published |  | 1 s3, 3 s21, 1 s111 | [Dun85b](@cite) | [WV15](@cite) |
| 8 | 16 | `6.6e-33` | PI | 2.7e-02 … 1.4e-01 | 8.4e-03 | 0.94 | yes | published |  | 1 s3, 3 s21, 1 s111 | [Dun85b](@cite) | [ZCL09](@cite) |
| 9 | 19 | `7.5e-33` | PI | 2.6e-02 … 9.7e-02 | 2.1e-02 | 0.96 | yes | published |  | 1 s3, 4 s21, 1 s111 | [Dun85b](@cite) | [WV15](@cite) |
| 9 | 21 | `7.5e-65` | PI | 2.6e-02 … 9.4e-02 | 3.0e-02 | 0.87 | yes | refined |  | 3 s21, 2 s111 |  | [TWB05](@cite) (symmetry orbits detected from the published points; refined in 512-bit BigFloat) |
| 10 | 24 | `3.2e-65` | PI | 9.6e-03 … 8.3e-02 | 2.2e-02 | 0.92 | no | refined |  | 10 m13, 4 plain |  | [XG10](@cite) (refined in 512-bit BigFloat) |
| 10 | 25 | `4.0e-33` | PI | 1.3e-02 … 8.2e-02 | 2.8e-02 | 0.88 | yes | published |  | 1 s3, 2 s21, 3 s111 |  | [WV15](@cite) |
| 11 | 28 | `1.9e-65` | PI | 1.0e-02 … 8.6e-02 | 7.3e-03 | 0.93 | yes | refined |  | 1 s3, 5 s21, 2 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 11 | 28 | `2.0e-12` | PB | 5.7e-03 … 8.7e-02 | 0 | 0.93 | no | published |  | 12 m12, 4 plain |  | [TWB05](@cite) |
| 12 | 33 | `4.8e-65` | PI | 7.9e-03 … 6.3e-02 | 2.1e-02 | 0.92 | yes | refined |  | 5 s21, 3 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 13 | 36 | `4.1e-65` | PI | 8.3e-03 … 5.2e-02 | 3.4e-03 | 0.97 | no | refined |  | 36 plain |  | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 13 | 37 | `1.0e-32` | PI | 6.1e-03 … 6.8e-02 | 5.1e-03 | 0.95 | yes | published |  | 1 s3, 4 s21, 4 s111 |  | [WV15](@cite) |
| 14 | 42 | `1.7e-32` | PI | 4.9e-03 … 5.2e-02 | 1.3e-03 | 0.95 | yes | published |  | 6 s21, 4 s111 |  | [WV15](@cite) |
| 14 | 45 | `7.4e-65` | PI | 7.0e-04 … 5.2e-02 | 2.4e-03 | 0.89 | yes | refined |  | 5 s21, 5 s111 |  | [TWB05](@cite) (symmetry orbits detected from the published points; refined in 512-bit BigFloat) |
| 14 | 46 | `5.7e-33` | PI | 1.7e-03 … 5.9e-02 | 7.1e-03 | 0.87 | yes | published |  | 1 s3, 7 s21, 4 s111 |  | [ZCL09](@cite) |
| 15 | 49 | `6.3e-65` | PI | 3.0e-03 … 4.7e-02 | 9.1e-03 | 0.93 | yes | refined |  | 1 s3, 6 s21, 5 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 16 | 55 | `4.0e-33` | PB | 1.7e-03 … 4.5e-02 | 0 | 0.93 | yes | published |  | 1 s3, 6 s21, 6 s111 |  | [WV15](@cite) |
| 16 | 55 | `5.8e-12` | PB | 3.1e-04 … 4.6e-02 | 0 | 0.93 | no | published |  | 55 plain |  | [TWB05](@cite) |
| 17 | 60 | `5.3e-65` | PI | 2.8e-03 … 3.8e-02 | 1.2e-02 | 0.95 | yes | refined |  | 6 s21, 7 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 18 | 66 | `3.6e-65` | PI | 1.3e-03 … 3.2e-02 | 7.1e-03 | 0.96 | no | refined |  | 66 plain |  | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 18 | 67 | `8.2e-65` | PI | 1.2e-03 … 3.6e-02 | 5.5e-04 | 0.95 | yes | refined |  | 1 s3, 6 s21, 8 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 19 | 73 | `7.1e-65` | PI | 1.8e-03 … 3.4e-02 | 2.1e-03 | 0.96 | yes | refined |  | 1 s3, 8 s21, 8 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 20 | 78 | `3.4e-65` | PI | 1.1e-03 … 3.2e-02 | 2.4e-03 | 0.99 | no | refined |  | 78 plain |  | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 20 | 79 | `7.4e-65` | PI | 1.6e-03 … 2.8e-02 | 4.9e-03 | 0.97 | yes | refined |  | 1 s3, 8 s21, 9 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 20 | 88 | `1.1e-32` | PI | 1.3e-03 … 2.7e-02 | 2.7e-03 | 0.88 | yes | published |  | 1 s3, 5 s21, 12 s111 |  | [ZCL09](@cite) |
| 21 | 91 | `5.4e-65` | PI | 3.4e-04 … 2.8e-02 | 3.6e-03 | 0.93 | yes | refined |  | 1 s3, 6 s21, 12 s111 |  | [TWB05](@cite) (symmetry orbits detected from the published points; refined in 512-bit BigFloat) |
| 23 | 105 | `4.4e-65` | PI | 3.2e-04 … 2.0e-02 | 8.5e-04 | 0.95 | no | refined |  | 105 plain |  | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 25 | 120 | `5.8e-65` | PB | 7.4e-04 … 1.9e-02 | 0 | 0.97 | no | refined |  | 120 plain |  | [TWB05](@cite) (refined in 256-bit BigFloat) |
