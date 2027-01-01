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
| 2 | 3 | `1.0e-64` | PB | 3.3e-01 … 3.3e-01 | 0 | 0.67 | yes | published | analytic | 1 s21 | [Str71](@cite) | [LJ75](@cite) |
| 2 | 3 | `3.8e-64` | PI | 3.3e-01 … 3.3e-01 | 1.7e-01 | 0.67 | yes | refined |  | 1 s21 | [Str71](@cite) | [TWB05](@cite) |
| 2 | 3 | `3.8e-64` | PI | 3.3e-01 … 3.3e-01 | 1.7e-01 | 0.67 | yes | refined |  | 1 s21 | [Str71](@cite) | [WV15](@cite) (refined from 33 digits, largest change 3.3e-34) |
| 2 | 4 | `2.9e-65` | PB | 8.3e-02 … 7.5e-01 | 0 | 0.50 | yes | published | analytic | 1 s3, 1 s21 |  | [LJ75](@cite) |
| 3 | 4 | `1.0e-64` | NI | -5.6e-01 … 5.2e-01 | 2.0e-01 | 0.83 | yes | published | analytic | 1 s3, 1 s21 | [HS56](@cite) | [LJ75](@cite) |
| 3 | 4 | `1.4e-64` | PB | 1.3e-01 … 3.8e-01 | 0 | 0.83 | no | refined |  | 1 m23, 2 plain |  | [Hil77](@cite) (refined from 9 digits, largest change 1.3e-09) |
| 3 | 4 | `1.8e-64` | PI | 1.8e-01 … 3.2e-01 | 7.5e-02 | 0.83 | no | refined |  | 2 m23 |  | [Hil77](@cite) (refined from 9 digits, largest change 1.7e-09) |
| 3 | 7 | `2.6e-64` | PB | 5.0e-02 … 4.5e-01 | 0 | 0.48 | yes | published | analytic | 1 s3, 2 s21 |  | [LJ75](@cite) |
| 4 | 6 | `2.0e-65` | PI | 1.1e-01 … 2.2e-01 | 9.2e-02 | 0.83 | yes | refined |  | 2 s21 | [Cow73](@cite) | [TWB05](@cite) (symmetry orbits detected from the published points; refined in 512-bit BigFloat) |
| 4 | 6 | `9.1e-64` | PI | 1.1e-01 … 2.2e-01 | 9.2e-02 | 0.83 | yes | refined |  | 2 s21 | [Cow73](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 3.4e-17) |
| 4 | 6 | `9.1e-64` | PI | 1.1e-01 … 2.2e-01 | 9.2e-02 | 0.83 | yes | refined |  | 2 s21 | [Cow73](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.7e-34) |
| 4 | 9 | `3.9e-64` | PB | 2.1e-02 … 2.5e-01 | 0 | 0.56 | yes | published | analytic | 3 s21 |  | [LJ75](@cite) |
| 4 | 10 | `3.6e-64` | NB | -1.7e-02 … 4.5e-01 | 0 | 0.50 | yes | published | analytic | 1 s3, 1 s21, 1 s111 |  | [LJ75](@cite) |
| 5 | 7 | `8.1e-64` | PI | 1.3e-01 … 2.3e-01 | 6.0e-02 | 1.00 | yes | published | analytic | 1 s3, 2 s21 | [Rad48](@cite) | [LJ75](@cite) |
| 5 | 7 | `8.1e-64` | PI | 1.3e-01 … 2.3e-01 | 6.0e-02 | 1.00 | yes | refined |  | 1 s3, 2 s21 | [Rad48](@cite) | [WV15](@cite) (refined from 33 digits, largest change 6.7e-34) |
| 5 | 7 | `8.1e-64` | PI | 1.3e-01 … 2.3e-01 | 6.0e-02 | 1.00 | yes | refined |  | 1 s3, 2 s21 | [Rad48](@cite) | [WX03](@cite) (refined from 16 digits, largest change 5.3e-17) |
| 5 | 10 | `3.0e-64` | PB | 1.1e-02 … 2.5e-01 | 0 | 0.70 | yes | published | analytic | 1 s3, 3 s21 |  | [LJ75](@cite) |
| 5 | 10 | `5.5e-64` | PB | 1.3e-02 … 2.3e-01 | 0 | 0.70 | no | refined |  | 10 plain |  | [TWB05](@cite) (refined from 13 digits, largest change 2.1e-13) |
| 6 | 12 | `1.3e-64` | PI | 5.1e-02 … 1.2e-01 | 5.3e-02 | 0.78 | yes | refined |  | 2 s21, 1 s111 | [Cow73](@cite) | [WV15](@cite) (refined from 33 digits, largest change 5.6e-34) |
| 6 | 12 | `8.6e-65` | PI | 5.1e-02 … 1.2e-01 | 5.3e-02 | 0.78 | yes | refined |  | 2 s21, 1 s111 | [Cow73](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 3.9e-14) |
| 6 | 13 | `1.0e-63` | PB | 2.7e-02 … 1.5e-01 | 0 | 0.72 | yes | refined |  | 1 s3, 2 s21, 1 s111 |  | [LJ75](@cite) (refined from 16 digits, largest change 2.8e-16) |
| 6 | 16 | `3.2e-64` | NB | -5.8e-01 … 4.1e-01 | 0 | 0.58 | yes | published | analytic | 1 s3, 3 s21, 1 s111 |  | [LJ75](@cite) |
| 7 | 12 | `2.2e-65` | PI | 5.3e-02 … 1.3e-01 | 3.4e-02 | 1.00 | no | refined |  | 4 a3 |  | [Gat88](@cite) (refined in 256-bit BigFloat) |
| 7 | 13 | `5.2e-64` | NI | -1.5e-01 … 1.8e-01 | 4.9e-02 | 0.92 | yes | refined |  | 1 s3, 2 s21, 1 s111 | [Cow73](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 6.8e-14) |
| 7 | 14 | `6.8e-64` | NO | -2.8e-03 … 1.4e-01 | -6.0e-01 | 0.86 | no | refined |  | 5 m23, 4 plain |  | [Gun75](@cite) (refined from 12 digits, largest change 3.1e-13) |
| 7 | 15 | `8.1e-64` | PI | 1.7e-02 … 1.3e-01 | 3.4e-02 | 0.80 | yes | refined |  | 3 s21, 1 s111 |  | [WV15](@cite) (refined from 33 digits, largest change 3.1e-34) |
| 7 | 15 | `9.5e-65` | PI | 5.1e-03 … 1.3e-01 | 1.5e-08 | 0.80 | yes | refined |  | 3 s21, 1 s111 |  | [TWB05](@cite) (symmetry orbits detected from the published points; refined in 512-bit BigFloat) |
| 7 | 16 | `2.5e-64` | PB | 4.0e-03 … 1.8e-01 | 0 | 0.75 | yes | refined |  | 1 s3, 3 s21, 1 s111 |  | [LJ75](@cite) (refined from 16 digits, largest change 2.7e-16) |
| 8 | 16 | `7.5e-64` | PI | 2.7e-02 … 1.4e-01 | 8.4e-03 | 0.94 | yes | refined |  | 1 s3, 3 s21, 1 s111 | [LJ75](@cite) | [WV15](@cite) (refined from 33 digits, largest change 1.4e-33) |
| 8 | 16 | `7.5e-64` | PI | 2.7e-02 … 1.4e-01 | 8.4e-03 | 0.94 | yes | refined |  | 1 s3, 3 s21, 1 s111 | [LJ75](@cite) | [ZCL09](@cite) (refined from 33 digits, largest change 4.9e-35) |
| 8 | 16 | `7.8e-64` | PI | 2.7e-02 … 1.4e-01 | 8.4e-03 | 0.94 | yes | refined |  | 1 s3, 3 s21, 1 s111 |  | [LJ75](@cite) (refined from 16 digits, largest change 9.7e-16) |
| 8 | 16 | `8.7e-64` | NI | -2.8e-01 … 2.2e-01 | 3.4e-02 | 0.94 | yes | refined |  | 1 s3, 3 s21, 1 s111 |  | [LJ75](@cite) (refined from 16 digits, largest change 7.6e-15) |
| 8 | 21 | `4.8e-63` | NB | -2.8e-01 … 3.5e-01 | 0 | 0.71 | yes | refined |  | 5 s21, 1 s111 |  | [LJ75](@cite) (refined from 16 digits, largest change 3.3e-14) |
| 9 | 19 | `1.7e-63` | PI | 2.6e-02 … 9.7e-02 | 2.1e-02 | 0.96 | yes | refined |  | 1 s3, 4 s21, 1 s111 |  | [LJ75](@cite) (refined from 16 digits, largest change 2.7e-15) |
| 9 | 19 | `1.7e-63` | PI | 2.6e-02 … 9.7e-02 | 2.1e-02 | 0.96 | yes | refined |  | 1 s3, 4 s21, 1 s111 | [LJ75](@cite) | [WV15](@cite) (refined from 33 digits, largest change 1.7e-33) |
| 9 | 21 | `7.5e-65` | PI | 2.6e-02 … 9.4e-02 | 3.0e-02 | 0.87 | yes | refined |  | 3 s21, 2 s111 |  | [TWB05](@cite) (symmetry orbits detected from the published points; refined in 512-bit BigFloat) |
| 9 | 22 | `8.8e-64` | PB | 3.5e-04 … 1.1e-01 | 0 | 0.83 | yes | refined |  | 1 s3, 5 s21, 1 s111 |  | [LJ75](@cite) (refined from 16 digits, largest change 3.6e-16) |
| 10 | 24 | `3.2e-65` | PI | 9.6e-03 … 8.3e-02 | 2.2e-02 | 0.92 | no | refined |  | 10 m13, 4 plain |  | [XG10](@cite) (refined in 512-bit BigFloat) |
| 10 | 24 | `3.5e-64` | PB | 1.1e-02 … 9.5e-02 | 0 | 0.92 | no | refined |  | 24 plain |  | [Tay08](@cite) (refined from 17 digits, largest change 3.2e-16) |
| 10 | 25 | `3.4e-64` | PI | 1.3e-02 … 8.2e-02 | 2.8e-02 | 0.88 | yes | refined |  | 1 s3, 2 s21, 3 s111 |  | [WV15](@cite) (refined from 33 digits, largest change 3.9e-34) |
| 10 | 25 | `5.0e-64` | PI | 6.9e-03 … 8.4e-02 | 4.3e-03 | 0.88 | yes | refined |  | 1 s3, 4 s21, 2 s111 |  | [WX03](@cite) (refined from 16 digits, largest change 5.3e-17) |
| 11 | 27 | `4.5e-64` | PI | 1.1e-02 … 6.8e-02 | 2.5e-03 | 0.96 | no | refined |  | 27 plain |  | [Tay08](@cite) (refined from 17 digits, largest change 9.3e-15) |
| 11 | 27 | `7.5e-64` | PO | 9.3e-04 … 7.7e-02 | -6.9e-02 | 0.96 | yes | refined |  | 5 s21, 2 s111 |  | [LJ75](@cite) (refined from 16 digits, largest change 1.8e-14) |
| 11 | 28 | `1.1e-63` | PB | 5.7e-03 … 8.7e-02 | 0 | 0.93 | no | refined |  | 12 m12, 4 plain |  | [TWB05](@cite) (refined from 13 digits, largest change 2.3e-13) |
| 11 | 28 | `1.2e-63` | PB | 7.4e-03 … 8.8e-02 | 0 | 0.93 | yes | refined |  | 1 s3, 5 s21, 2 s111 |  | [LJ75](@cite) (refined from 16 digits, largest change 1.0e-14) |
| 11 | 28 | `1.9e-65` | PI | 1.0e-02 … 8.6e-02 | 7.3e-03 | 0.93 | yes | refined |  | 1 s3, 5 s21, 2 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 12 | 32 | `4.9e-64` | PB | 4.9e-03 … 7.5e-02 | 0 | 0.95 | no | refined |  | 32 plain |  | [Tay08](@cite) (refined from 17 digits, largest change 1.1e-15) |
| 12 | 33 | `4.8e-65` | PI | 7.9e-03 … 6.3e-02 | 2.1e-02 | 0.92 | yes | refined |  | 5 s21, 3 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 13 | 36 | `4.1e-65` | PI | 8.3e-03 … 5.2e-02 | 3.4e-03 | 0.97 | no | refined |  | 36 plain |  | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 13 | 37 | `8.3e-64` | PI | 6.1e-03 … 6.8e-02 | 5.1e-03 | 0.95 | yes | refined |  | 1 s3, 4 s21, 4 s111 |  | [WV15](@cite) (refined from 33 digits, largest change 2.1e-33) |
| 14 | 42 | `9.1e-64` | PI | 4.9e-03 … 5.2e-02 | 1.3e-03 | 0.95 | yes | refined |  | 6 s21, 4 s111 | [Dun85b](@cite) | [WV15](@cite) (refined from 33 digits, largest change 1.3e-33) |
| 14 | 45 | `7.4e-65` | PI | 7.0e-04 … 5.2e-02 | 2.4e-03 | 0.89 | yes | refined |  | 5 s21, 5 s111 |  | [TWB05](@cite) (symmetry orbits detected from the published points; refined in 512-bit BigFloat) |
| 14 | 46 | `1.2e-63` | PI | 1.7e-03 … 5.9e-02 | 7.1e-03 | 0.87 | yes | refined |  | 1 s3, 7 s21, 4 s111 |  | [ZCL09](@cite) (refined from 33 digits, largest change 4.8e-35) |
| 15 | 49 | `6.3e-65` | PI | 3.0e-03 … 4.7e-02 | 9.1e-03 | 0.93 | yes | refined |  | 1 s3, 6 s21, 5 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 15 | 54 | `6.8e-64` | PI | 3.6e-03 … 3.3e-02 | 5.1e-03 | 0.84 | yes | refined |  | 6 s21, 6 s111 |  | [WX03](@cite) (refined from 16 digits, largest change 5.9e-17) |
| 16 | 55 | `3.9e-64` | PB | 3.1e-04 … 4.6e-02 | 0 | 0.93 | no | refined |  | 55 plain |  | [TWB05](@cite) (refined from 13 digits, largest change 4.6e-13) |
| 16 | 55 | `4.3e-64` | PB | 1.7e-03 … 4.5e-02 | 0 | 0.93 | yes | refined |  | 1 s3, 6 s21, 6 s111 |  | [WV15](@cite) (refined from 33 digits, largest change 7.5e-34) |
| 17 | 60 | `5.3e-65` | PI | 2.8e-03 … 3.8e-02 | 1.2e-02 | 0.95 | yes | refined |  | 6 s21, 7 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 18 | 66 | `3.6e-65` | PI | 1.3e-03 … 3.2e-02 | 7.1e-03 | 0.96 | no | refined |  | 66 plain |  | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 18 | 67 | `8.2e-65` | PI | 1.2e-03 … 3.6e-02 | 5.5e-04 | 0.95 | yes | refined |  | 1 s3, 6 s21, 8 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 19 | 73 | `7.1e-65` | PI | 1.8e-03 … 3.4e-02 | 2.1e-03 | 0.96 | yes | refined |  | 1 s3, 8 s21, 8 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 20 | 78 | `3.4e-65` | PI | 1.1e-03 … 3.2e-02 | 2.4e-03 | 0.99 | no | refined |  | 78 plain |  | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 20 | 79 | `7.4e-65` | PI | 1.6e-03 … 2.8e-02 | 4.9e-03 | 0.97 | yes | refined |  | 1 s3, 8 s21, 9 s111 |  | [WV15](@cite) (refined in 512-bit BigFloat) |
| 20 | 85 | `5.8e-64` | PI | 1.7e-03 … 2.8e-02 | 1.5e-03 | 0.91 | yes | refined |  | 1 s3, 8 s21, 10 s111 |  | [WX03](@cite) (refined from 16 digits, largest change 5.4e-17) |
| 20 | 88 | `9.3e-64` | PI | 1.3e-03 … 2.7e-02 | 2.7e-03 | 0.88 | yes | refined |  | 1 s3, 5 s21, 12 s111 |  | [ZCL09](@cite) (refined from 33 digits, largest change 5.2e-35) |
| 21 | 91 | `5.4e-65` | PI | 3.4e-04 … 2.8e-02 | 3.6e-03 | 0.93 | yes | refined |  | 1 s3, 6 s21, 12 s111 |  | [TWB05](@cite) (symmetry orbits detected from the published points; refined in 512-bit BigFloat) |
| 23 | 105 | `4.4e-65` | PI | 3.2e-04 … 2.0e-02 | 8.5e-04 | 0.95 | no | refined |  | 105 plain |  | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 25 | 120 | `5.8e-65` | PB | 7.4e-04 … 1.9e-02 | 0 | 0.97 | no | refined |  | 120 plain |  | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 25 | 126 | `5.0e-64` | PI | 6.9e-04 … 2.0e-02 | 1.3e-03 | 0.93 | yes | refined |  | 10 s21, 16 s111 |  | [WX03](@cite) (refined from 16 digits, largest change 5.1e-17) |
| 30 | 168 | `6.1e-65` | PI | 2.5e-04 … 1.3e-02 | 3.6e-03 | 0.98 | no | refined |  | 56 a3 |  | [XG10](@cite) (refined in 512-bit BigFloat) |
| 30 | 175 | `9.4e-64` | PI | 3.0e-04 … 1.6e-02 | 9.3e-04 | 0.94 | yes | refined |  | 1 s3, 12 s21, 23 s111 |  | [WX03](@cite) (refined from 16 digits, largest change 4.5e-17) |
| 50 | 453 | `7.5e-65` | PI | 3.7e-05 … 5.9e-03 | 8.6e-04 | 0.98 | yes | refined |  | 17 s21, 67 s111 |  | [XG10](@cite) (refined in 512-bit BigFloat) |
