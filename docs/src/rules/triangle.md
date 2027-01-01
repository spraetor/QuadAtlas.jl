# Triangle Rules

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
[symmetry orbits](../orbits.md#Triangle).

| Degree | Points | Accuracy | Quality | Weights | Margin | E | Symmetric | Family | Orbits | First publication | Found in |
| ---: | ---: | ---: | :---: | :---: | ---: | ---: | :---: | :--- | :--- | :--- | :--- |
| 1 | 1 | `0` | PI | 1.0e+00 … 1.0e+00 | 3.3e-01 | 1.00 | yes |  | 1 s3 | [Str71](@cite) | [WV15](@cite) (published), [WHZ26](@cite) (published) |
| 2 | 3 | `1.0e-64` | PB | 3.3e-01 … 3.3e-01 | 0 | 0.67 | yes | analytic | 1 s21 | [Str71](@cite) | [LJ75](@cite) (published) |
| 2 | 3 | `3.8e-64` | PI | 3.3e-01 … 3.3e-01 | 1.7e-01 | 0.67 | yes |  | 1 s21 | [Str71](@cite) | [TWB05](@cite) (refined), [WV15](@cite) (refined from 33 digits, largest change 3.3e-34), [WHZ26](@cite) (published) |
| 2 | 4 | `2.9e-65` | PB | 8.3e-02 … 7.5e-01 | 0 | 0.50 | yes | analytic | 1 s3, 1 s21 | [LJ75](@cite) | [LJ75](@cite) (published) |
| 3 | 4 | `1.0e-64` | NI | -5.6e-01 … 5.2e-01 | 2.0e-01 | 0.83 | yes | analytic | 1 s3, 1 s21 | [HS56](@cite) | [LJ75](@cite) (published) |
| 3 | 4 | `1.4e-64` | PB | 1.3e-01 … 3.8e-01 | 0 | 0.83 | no |  | 1 m23, 2 plain | [Hil77](@cite) | [Hil77](@cite) (refined from 9 digits, largest change 1.3e-09) |
| 3 | 4 | `1.8e-64` | PI | 1.8e-01 … 3.2e-01 | 7.5e-02 | 0.83 | no |  | 2 m23 | [Hil77](@cite) | [Hil77](@cite) (refined from 9 digits, largest change 1.7e-09) |
| 3 | 6 | `5.6e-64` | PI | 1.6e-01 … 1.8e-01 | 1.1e-01 | 0.56 | yes |  | 2 s21 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 3 | 7 | `2.6e-64` | PB | 5.0e-02 … 4.5e-01 | 0 | 0.48 | yes | analytic | 1 s3, 2 s21 | [LJ75](@cite) | [LJ75](@cite) (published) |
| 4 | 6 | `2.0e-65` | PI | 1.1e-01 … 2.2e-01 | 9.2e-02 | 0.83 | yes |  | 2 s21 | [Cow73](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 3.4e-17), [TWB05](@cite) (refined, symmetry orbits detected from the published points; refined in 512-bit BigFloat), [WV15](@cite) (refined from 33 digits, largest change 4.7e-34), [WHZ26](@cite) (published) |
| 4 | 9 | `3.9e-64` | PB | 2.1e-02 … 2.5e-01 | 0 | 0.56 | yes | analytic | 3 s21 | [LJ75](@cite) | [LJ75](@cite) (published) |
| 4 | 10 | `3.6e-64` | NB | -1.7e-02 … 4.5e-01 | 0 | 0.50 | yes | analytic | 1 s3, 1 s21, 1 s111 | [LJ75](@cite) | [LJ75](@cite) (published) |
| 5 | 7 | `8.1e-64` | PI | 1.3e-01 … 2.2e-01 | 6.0e-02 | 1.00 | yes | analytic | 1 s3, 2 s21 | [Rad48](@cite) | [LJ75](@cite) (published), [WX03](@cite) (refined from 16 digits, largest change 5.3e-17), [WV15](@cite) (refined from 33 digits, largest change 6.7e-34), [WHZ26](@cite) (published) |
| 5 | 10 | `3.0e-64` | PB | 1.1e-02 … 2.5e-01 | 0 | 0.70 | yes | analytic | 1 s3, 3 s21 | [LJ75](@cite) | [LJ75](@cite) (published) |
| 5 | 10 | `5.5e-64` | PB | 1.3e-02 … 2.3e-01 | 0 | 0.70 | no |  | 10 plain | [TWB05](@cite) | [TWB05](@cite) (refined from 13 digits, largest change 2.1e-13) |
| 6 | 12 | `8.6e-65` | PI | 5.1e-02 … 1.2e-01 | 5.3e-02 | 0.78 | yes |  | 2 s21, 1 s111 | [Cow73](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 3.9e-14), [WV15](@cite) (refined from 33 digits, largest change 5.6e-34), [WHZ26](@cite) (published) |
| 6 | 13 | `1.0e-63` | PB | 2.7e-02 … 1.5e-01 | 0 | 0.72 | yes |  | 1 s3, 2 s21, 1 s111 | [LJ75](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 2.8e-16) |
| 6 | 16 | `3.2e-64` | NB | -5.8e-01 … 4.1e-01 | 0 | 0.58 | yes | analytic | 1 s3, 3 s21, 1 s111 | [LJ75](@cite) | [LJ75](@cite) (published) |
| 7 | 12 | `2.2e-65` | PI | 5.3e-02 … 1.3e-01 | 3.4e-02 | 1.00 | no |  | 4 a3 | [Gat88](@cite) | [Gat88](@cite) (refined in 256-bit BigFloat) |
| 7 | 13 | `5.2e-64` | NI | -1.5e-01 … 1.8e-01 | 4.9e-02 | 0.92 | yes |  | 1 s3, 2 s21, 1 s111 | [Cow73](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 6.8e-14) |
| 7 | 14 | `6.8e-64` | NO | -2.8e-03 … 1.4e-01 | -6.0e-01 | 0.86 | no |  | 5 m23, 4 plain | [Gun75](@cite) | [Gun75](@cite) (refined from 12 digits, largest change 3.1e-13) |
| 7 | 15 | `4.9e-64` | PB | 5.1e-03 … 1.3e-01 | 0 | 0.80 | yes |  | 3 s21, 1 s111 | [TWB05](@cite) | [TWB05](@cite) (refined from 13 digits, largest change 5.1e-14) |
| 7 | 15 | `8.1e-64` | PI | 1.7e-02 … 1.3e-01 | 3.4e-02 | 0.80 | yes |  | 3 s21, 1 s111 | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 3.1e-34) |
| 7 | 15 | `1.7e-64` | PI | 3.5e-02 … 1.1e-01 | 4.4e-02 | 0.80 | yes |  | 3 s21, 1 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 7 | 16 | `2.5e-64` | PB | 4.0e-03 … 1.8e-01 | 0 | 0.75 | yes |  | 1 s3, 3 s21, 1 s111 | [LJ75](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 2.7e-16) |
| 8 | 16 | `8.7e-64` | NI | -2.8e-01 … 2.2e-01 | 3.4e-02 | 0.94 | yes |  | 1 s3, 3 s21, 1 s111 | [LJ75](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 7.6e-15) |
| 8 | 16 | `7.5e-64` | PI | 2.7e-02 … 1.4e-01 | 8.4e-03 | 0.94 | yes |  | 1 s3, 3 s21, 1 s111 | [LJ75](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 9.7e-16), [ZCL09](@cite) (refined from 33 digits, largest change 4.9e-35), [WV15](@cite) (refined from 33 digits, largest change 1.4e-33), [WHZ26](@cite) (published) |
| 8 | 21 | `4.8e-63` | NB | -2.8e-01 … 3.5e-01 | 0 | 0.71 | yes |  | 5 s21, 1 s111 | [LJ75](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 3.3e-14) |
| 9 | 19 | `1.7e-63` | PI | 2.6e-02 … 9.7e-02 | 2.1e-02 | 0.96 | yes |  | 1 s3, 4 s21, 1 s111 | [LJ75](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 2.7e-15), [WV15](@cite) (refined from 33 digits, largest change 1.7e-33), [WHZ26](@cite) (published) |
| 9 | 21 | `7.5e-65` | PI | 2.6e-02 … 9.4e-02 | 3.0e-02 | 0.87 | yes |  | 3 s21, 2 s111 | [TWB05](@cite) | [TWB05](@cite) (refined, symmetry orbits detected from the published points; refined in 512-bit BigFloat) |
| 9 | 22 | `8.8e-64` | PB | 3.5e-04 … 1.1e-01 | 0 | 0.83 | yes |  | 1 s3, 5 s21, 1 s111 | [LJ75](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 3.6e-16) |
| 10 | 24 | `3.5e-64` | PB | 1.1e-02 … 9.5e-02 | 0 | 0.92 | no |  | 24 plain | [Tay08](@cite) | [Tay08](@cite) (refined from 17 digits, largest change 3.2e-16) |
| 10 | 24 | `3.2e-65` | PI | 9.6e-03 … 8.3e-02 | 2.2e-02 | 0.92 | no |  | 10 m13, 4 plain | [XG10](@cite) | [XG10](@cite) (refined in 512-bit BigFloat) |
| 10 | 25 | `3.4e-64` | PI | 1.3e-02 … 8.2e-02 | 2.8e-02 | 0.88 | yes |  | 1 s3, 2 s21, 3 s111 | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 3.9e-34) |
| 10 | 25 | `5.0e-64` | PI | 6.9e-03 … 8.4e-02 | 4.3e-03 | 0.88 | yes |  | 1 s3, 4 s21, 2 s111 | [WX03](@cite) | [WX03](@cite) (refined from 16 digits, largest change 5.3e-17) |
| 10 | 25 | `3.0e-64` | PI | 3.2e-03 … 7.8e-02 | 7.8e-03 | 0.88 | yes |  | 1 s3, 4 s21, 2 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 11 | 27 | `4.5e-64` | PI | 1.1e-02 … 6.8e-02 | 2.5e-03 | 0.96 | no |  | 27 plain | [Tay08](@cite) | [Tay08](@cite) (refined from 17 digits, largest change 9.3e-15) |
| 11 | 27 | `7.5e-64` | PO | 9.3e-04 … 7.7e-02 | -6.9e-02 | 0.96 | yes |  | 5 s21, 2 s111 | [LJ75](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 1.8e-14) |
| 11 | 28 | `1.2e-63` | PB | 7.4e-03 … 8.8e-02 | 0 | 0.93 | yes |  | 1 s3, 5 s21, 2 s111 | [LJ75](@cite) | [LJ75](@cite) (refined from 16 digits, largest change 1.0e-14) |
| 11 | 28 | `1.1e-63` | PB | 5.7e-03 … 8.7e-02 | 0 | 0.93 | no |  | 12 m12, 4 plain | [TWB05](@cite) | [TWB05](@cite) (refined from 13 digits, largest change 2.3e-13) |
| 11 | 28 | `1.2e-63` | PI | 1.0e-02 … 8.6e-02 | 7.3e-03 | 0.93 | yes |  | 1 s3, 5 s21, 2 s111 | [WV15](@cite) | [WV15](@cite) (refined from 38 digits, largest change 2.4e-39) |
| 11 | 28 | `7.0e-64` | PI | 1.2e-02 … 8.2e-02 | 3.3e-03 | 0.93 | yes |  | 1 s3, 5 s21, 2 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 12 | 32 | `4.9e-64` | PB | 4.9e-03 … 7.5e-02 | 0 | 0.95 | no |  | 32 plain | [Tay08](@cite) | [Tay08](@cite) (refined from 17 digits, largest change 1.1e-15) |
| 12 | 33 | `4.8e-65` | PI | 7.9e-03 … 6.3e-02 | 2.1e-02 | 0.92 | yes |  | 5 s21, 3 s111 | [WV15](@cite) | [WV15](@cite) (refined in 512-bit BigFloat) |
| 12 | 33 | `9.4e-64` | PI | 6.2e-03 … 6.3e-02 | 2.1e-02 | 0.92 | yes |  | 5 s21, 3 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 13 | 36 | `4.1e-65` | PI | 8.3e-03 … 5.2e-02 | 3.4e-03 | 0.97 | no |  | 36 plain | [TWB05](@cite) | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 13 | 37 | `8.3e-64` | PI | 6.1e-03 … 6.8e-02 | 5.1e-03 | 0.95 | yes |  | 1 s3, 4 s21, 4 s111 | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 2.1e-33) |
| 13 | 37 | `7.7e-64` | PI | 8.0e-03 … 5.2e-02 | 7.5e-03 | 0.95 | yes |  | 1 s3, 6 s21, 3 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 14 | 42 | `9.1e-64` | PI | 4.9e-03 … 5.2e-02 | 1.3e-03 | 0.95 | yes |  | 6 s21, 4 s111 | [Dun85b](@cite) | [WV15](@cite) (refined from 33 digits, largest change 1.3e-33), [WHZ26](@cite) (published) |
| 14 | 45 | `6.6e-64` | PB | 5.3e-04 … 5.2e-02 | 0 | 0.89 | yes |  | 5 s21, 5 s111 | [TWB05](@cite) | [TWB05](@cite) (refined from 13 digits, largest change 6.2e-14) |
| 14 | 46 | `1.2e-63` | PI | 1.7e-03 … 5.9e-02 | 7.1e-03 | 0.87 | yes |  | 1 s3, 7 s21, 4 s111 | [ZCL09](@cite) | [ZCL09](@cite) (refined from 33 digits, largest change 4.8e-35) |
| 15 | 49 | `9.0e-64` | PI | 3.0e-03 … 4.7e-02 | 9.1e-03 | 0.93 | yes |  | 1 s3, 6 s21, 5 s111 | [WV15](@cite) | [WV15](@cite) (refined from 38 digits, largest change 2.4e-39) |
| 15 | 49 | `7.7e-64` | PI | 2.8e-03 … 4.7e-02 | 8.4e-03 | 0.93 | yes |  | 1 s3, 6 s21, 5 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 15 | 54 | `6.8e-64` | PI | 3.6e-03 … 3.3e-02 | 5.1e-03 | 0.84 | yes |  | 6 s21, 6 s111 | [WX03](@cite) | [WX03](@cite) (refined from 16 digits, largest change 5.9e-17) |
| 16 | 55 | `4.3e-64` | PB | 1.7e-03 … 4.5e-02 | 0 | 0.93 | yes |  | 1 s3, 6 s21, 6 s111 | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 7.5e-34) |
| 16 | 55 | `3.9e-64` | PB | 3.1e-04 … 4.6e-02 | 0 | 0.93 | no |  | 55 plain | [TWB05](@cite) | [TWB05](@cite) (refined from 13 digits, largest change 4.6e-13) |
| 16 | 55 | `4.2e-64` | PI | 3.6e-03 … 4.3e-02 | 8.5e-03 | 0.93 | yes |  | 1 s3, 6 s21, 6 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 17 | 60 | `5.3e-65` | PI | 2.8e-03 … 3.8e-02 | 1.2e-02 | 0.95 | yes |  | 6 s21, 7 s111 | [WV15](@cite) | [WV15](@cite) (refined in 512-bit BigFloat) |
| 17 | 60 | `7.5e-64` | PI | 1.1e-03 … 3.8e-02 | 4.2e-04 | 0.95 | yes |  | 8 s21, 6 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 18 | 66 | `3.6e-65` | PI | 1.3e-03 … 3.2e-02 | 7.1e-03 | 0.96 | no |  | 66 plain | [TWB05](@cite) | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 18 | 67 | `8.2e-65` | PI | 1.2e-03 … 3.6e-02 | 5.5e-04 | 0.95 | yes |  | 1 s3, 6 s21, 8 s111 | [WV15](@cite) | [WV15](@cite) (refined in 512-bit BigFloat) |
| 18 | 67 | `1.0e-63` | PI | 5.3e-04 … 3.3e-02 | 3.8e-03 | 0.95 | yes |  | 1 s3, 6 s21, 8 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 19 | 73 | `8.5e-64` | PI | 1.8e-03 … 3.4e-02 | 2.1e-03 | 0.96 | yes |  | 1 s3, 8 s21, 8 s111 | [WV15](@cite) | [WV15](@cite) (refined from 38 digits, largest change 2.6e-39) |
| 19 | 73 | `1.3e-63` | PI | 2.0e-03 … 3.4e-02 | 2.2e-03 | 0.96 | yes |  | 1 s3, 8 s21, 8 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 20 | 78 | `3.4e-65` | PI | 1.1e-03 … 3.2e-02 | 2.4e-03 | 0.99 | no |  | 78 plain | [TWB05](@cite) | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 20 | 79 | `7.4e-65` | PI | 1.6e-03 … 2.8e-02 | 4.9e-03 | 0.97 | yes |  | 1 s3, 8 s21, 9 s111 | [WV15](@cite) | [WV15](@cite) (refined in 512-bit BigFloat), [WHZ26](@cite) (published) |
| 20 | 85 | `5.8e-64` | PI | 1.7e-03 … 2.8e-02 | 1.5e-03 | 0.91 | yes |  | 1 s3, 8 s21, 10 s111 | [WX03](@cite) | [WX03](@cite) (refined from 16 digits, largest change 5.4e-17) |
| 20 | 88 | `9.3e-64` | PI | 1.3e-03 … 2.7e-02 | 2.7e-03 | 0.88 | yes |  | 1 s3, 5 s21, 12 s111 | [ZCL09](@cite) | [ZCL09](@cite) (refined from 33 digits, largest change 5.2e-35) |
| 21 | 87 | `9.3e-64` | PI | 1.5e-03 … 2.3e-02 | 6.0e-03 | 0.97 | yes |  | 9 s21, 10 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 21 | 91 | `5.4e-65` | PI | 3.4e-04 … 2.8e-02 | 3.6e-03 | 0.93 | yes |  | 1 s3, 6 s21, 12 s111 | [TWB05](@cite) | [TWB05](@cite) (refined, symmetry orbits detected from the published points; refined in 512-bit BigFloat) |
| 22 | 97 | `5.7e-64` | PI | 6.5e-04 … 2.2e-02 | 1.1e-03 | 0.95 | yes |  | 1 s3, 8 s21, 12 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 23 | 103 | `9.8e-64` | PI | 1.1e-03 … 2.5e-02 | 2.8e-03 | 0.97 | yes |  | 1 s3, 10 s21, 12 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 23 | 105 | `4.4e-65` | PI | 3.2e-04 … 2.0e-02 | 8.5e-04 | 0.95 | no |  | 105 plain | [TWB05](@cite) | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 24 | 111 | `7.4e-64` | PI | 8.0e-04 … 2.1e-02 | 1.5e-03 | 0.98 | yes |  | 11 s21, 13 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 25 | 120 | `5.8e-65` | PB | 7.4e-04 … 1.9e-02 | 0 | 0.97 | no |  | 120 plain | [TWB05](@cite) | [TWB05](@cite) (refined in 256-bit BigFloat) |
| 25 | 121 | `8.9e-64` | PI | 4.1e-04 … 2.2e-02 | 1.0e-03 | 0.97 | yes |  | 1 s3, 8 s21, 16 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 25 | 126 | `5.0e-64` | PI | 6.9e-04 … 2.0e-02 | 1.3e-03 | 0.93 | yes |  | 10 s21, 16 s111 | [WX03](@cite) | [WX03](@cite) (refined from 16 digits, largest change 5.1e-17) |
| 26 | 130 | `1.1e-63` | PI | 6.6e-04 … 2.0e-02 | 1.7e-03 | 0.97 | yes |  | 1 s3, 11 s21, 16 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 27 | 139 | `1.6e-63` | PI | 4.8e-04 … 1.9e-02 | 5.3e-04 | 0.97 | yes |  | 1 s3, 12 s21, 17 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 28 | 148 | `1.1e-63` | PI | 4.8e-04 … 1.8e-02 | 1.1e-03 | 0.98 | yes |  | 1 s3, 11 s21, 19 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 29 | 159 | `1.0e-63` | PI | 5.0e-04 … 1.3e-02 | 2.3e-03 | 0.97 | yes |  | 13 s21, 20 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 30 | 168 | `6.1e-65` | PI | 2.5e-04 … 1.3e-02 | 3.6e-03 | 0.98 | no |  | 56 a3 | [XG10](@cite) | [XG10](@cite) (refined in 512-bit BigFloat) |
| 30 | 169 | `7.0e-64` | PI | 4.3e-04 … 1.4e-02 | 1.1e-03 | 0.98 | yes |  | 1 s3, 12 s21, 22 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 30 | 175 | `9.4e-64` | PI | 3.0e-04 … 1.6e-02 | 9.3e-04 | 0.94 | yes |  | 1 s3, 12 s21, 23 s111 | [WX03](@cite) | [WX03](@cite) (refined from 16 digits, largest change 4.5e-17) |
| 31 | 181 | `7.3e-64` | PI | 3.3e-04 … 1.5e-02 | 8.0e-04 | 0.97 | yes |  | 1 s3, 12 s21, 24 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 32 | 192 | `9.9e-64` | PI | 2.7e-04 … 1.2e-02 | 2.2e-03 | 0.97 | yes |  | 14 s21, 25 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 33 | 202 | `7.1e-64` | PI | 7.8e-05 … 1.2e-02 | 1.7e-04 | 0.98 | yes |  | 1 s3, 15 s21, 26 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 34 | 214 | `7.7e-64` | PI | 2.6e-04 … 1.1e-02 | 1.6e-03 | 0.98 | yes |  | 1 s3, 13 s21, 29 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 35 | 226 | `1.1e-63` | PI | 2.5e-04 … 1.2e-02 | 3.0e-04 | 0.98 | yes |  | 1 s3, 13 s21, 31 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 36 | 240 | `7.1e-64` | PI | 1.7e-04 … 9.9e-03 | 3.2e-03 | 0.98 | yes |  | 14 s21, 33 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 37 | 250 | `1.2e-63` | PI | 1.8e-04 … 1.0e-02 | 1.1e-03 | 0.99 | yes |  | 1 s3, 15 s21, 34 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 38 | 265 | `1.2e-63` | PI | 1.2e-04 … 9.7e-03 | 1.2e-04 | 0.98 | yes |  | 1 s3, 16 s21, 36 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 39 | 277 | `1.3e-63` | PI | 1.7e-04 … 9.4e-03 | 1.4e-03 | 0.99 | yes |  | 1 s3, 16 s21, 38 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 40 | 292 | `1.2e-63` | PI | 1.0e-04 … 9.1e-03 | 5.1e-04 | 0.98 | yes |  | 1 s3, 17 s21, 40 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 41 | 304 | `8.6e-64` | PI | 1.1e-04 … 7.5e-03 | 2.1e-03 | 0.99 | yes |  | 1 s3, 17 s21, 42 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 42 | 321 | `7.3e-64` | PI | 8.4e-05 … 7.3e-03 | 1.1e-03 | 0.98 | yes |  | 17 s21, 45 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 43 | 337 | `8.0e-64` | PI | 1.0e-04 … 8.0e-03 | 6.3e-04 | 0.98 | yes |  | 1 s3, 18 s21, 47 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 44 | 349 | `1.0e-63` | PI | 8.6e-05 … 7.6e-03 | 4.7e-04 | 0.99 | yes |  | 1 s3, 18 s21, 49 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 45 | 367 | `1.3e-63` | PI | 2.1e-05 … 7.4e-03 | 9.1e-04 | 0.98 | yes |  | 1 s3, 18 s21, 52 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 46 | 382 | `1.0e-63` | PI | 2.0e-05 … 7.0e-03 | 9.6e-04 | 0.98 | yes |  | 1 s3, 19 s21, 54 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 47 | 397 | `7.2e-64` | PI | 7.1e-05 … 6.6e-03 | 3.3e-04 | 0.99 | yes |  | 1 s3, 20 s21, 56 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 48 | 415 | `8.5e-64` | PI | 4.9e-05 … 6.0e-03 | 1.5e-03 | 0.98 | yes |  | 1 s3, 18 s21, 60 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 49 | 430 | `5.9e-64` | PI | 5.9e-05 … 6.0e-03 | 5.1e-04 | 0.99 | yes |  | 1 s3, 19 s21, 62 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 50 | 448 | `9.3e-64` | PI | 3.2e-05 … 5.5e-03 | 2.6e-04 | 0.99 | yes |  | 1 s3, 21 s21, 64 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 50 | 453 | `7.5e-65` | PI | 3.7e-05 … 5.9e-03 | 8.6e-04 | 0.98 | yes |  | 17 s21, 67 s111 | [XG10](@cite) | [XG10](@cite) (refined in 512-bit BigFloat) |
| 51 | 468 | `1.1e-63` | PI | 6.2e-05 … 5.6e-03 | 1.0e-03 | 0.98 | yes |  | 20 s21, 68 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 52 | 484 | `9.7e-64` | PI | 4.5e-05 … 5.2e-03 | 7.5e-04 | 0.99 | yes |  | 1 s3, 21 s21, 70 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 53 | 504 | `1.1e-63` | PI | 4.9e-05 … 4.5e-03 | 9.8e-04 | 0.98 | yes |  | 24 s21, 72 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 54 | 522 | `1.2e-63` | PI | 3.8e-05 … 5.2e-03 | 5.4e-04 | 0.98 | yes |  | 22 s21, 76 s111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 55 | 541 | `8.1e-64` | PI | 4.3e-05 … 4.6e-03 | 1.4e-03 | 0.98 | yes |  | 1 s3, 22 s21, 79 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.1e-65) |
| 56 | 561 | `8.6e-64` | PI | 4.2e-05 … 4.4e-03 | 5.9e-04 | 0.98 | yes |  | 23 s21, 82 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.7e-65) |
| 57 | 579 | `1.0e-63` | PI | 3.7e-05 … 4.5e-03 | 3.6e-04 | 0.99 | yes |  | 23 s21, 85 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.5e-65) |
| 58 | 598 | `8.0e-64` | PI | 3.6e-05 … 4.5e-03 | 6.0e-04 | 0.99 | yes |  | 1 s3, 25 s21, 87 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.3e-65) |
| 59 | 628 | `9.5e-64` | PI | 3.2e-05 … 4.4e-03 | 6.0e-04 | 0.97 | yes |  | 1 s3, 25 s21, 92 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.6e-65) |
| 60 | 649 | `1.4e-63` | PI | 2.7e-05 … 4.2e-03 | 5.6e-04 | 0.97 | yes |  | 1 s3, 26 s21, 95 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.3e-65) |
| 61 | 670 | `1.1e-63` | PI | 2.8e-05 … 4.2e-03 | 6.6e-05 | 0.97 | yes |  | 1 s3, 25 s21, 99 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 6.0e-65) |
| 62 | 693 | `6.9e-64` | PI | 2.2e-05 … 3.6e-03 | 1.1e-03 | 0.97 | yes |  | 13 s21, 109 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.0e-65) |
| 63 | 709 | `1.4e-63` | PI | 2.4e-05 … 3.9e-03 | 2.7e-04 | 0.98 | yes |  | 1 s3, 26 s21, 105 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 7.3e-65) |
| 64 | 724 | `9.2e-64` | PI | 2.2e-05 … 3.2e-03 | 3.1e-04 | 0.99 | yes |  | 1 s3, 27 s21, 107 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.4e-65) |
| 65 | 748 | `9.9e-64` | PI | 2.3e-05 … 3.4e-03 | 8.2e-04 | 0.99 | yes |  | 1 s3, 27 s21, 111 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 4.6e-64) |
| 66 | 793 | `1.2e-63` | PI | 1.8e-05 … 3.6e-03 | 4.5e-04 | 0.96 | yes |  | 1 s3, 32 s21, 116 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.5e-65) |
| 67 | 808 | `1.2e-63` | PI | 1.9e-05 … 3.4e-03 | 9.7e-05 | 0.97 | yes |  | 1 s3, 29 s21, 120 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 8.5e-65) |
| 68 | 829 | `9.8e-64` | PI | 1.7e-05 … 2.9e-03 | 7.8e-05 | 0.97 | yes |  | 1 s3, 30 s21, 123 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 2.9e-64) |
| 69 | 865 | `9.3e-64` | PI | 1.6e-05 … 3.3e-03 | 1.9e-04 | 0.96 | yes |  | 1 s3, 34 s21, 127 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.5e-65) |
| 70 | 868 | `1.1e-63` | PI | 1.7e-05 … 3.1e-03 | 4.2e-04 | 0.98 | yes |  | 1 s3, 29 s21, 130 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 9.0e-65) |
| 71 | 913 | `9.2e-64` | PI | 1.4e-05 … 2.9e-03 | 4.8e-04 | 0.96 | yes |  | 1 s3, 34 s21, 135 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 6.8e-65) |
| 72 | 931 | `7.2e-64` | PI | 1.2e-05 … 2.9e-03 | 5.6e-04 | 0.97 | yes |  | 1 s3, 36 s21, 137 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 60 digits, largest change 5.0e-65) |
| 73 | 936 | `1.2e-63` | PI | 1.4e-05 … 2.9e-03 | 3.7e-04 | 0.99 | yes |  | 30 s21, 141 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.0e-65) |
| 74 | 1000 | `1.1e-63` | PI | 1.2e-05 … 2.9e-03 | 1.2e-04 | 0.95 | yes |  | 1 s3, 37 s21, 148 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 60 digits, largest change 6.0e-65) |
| 75 | 1024 | `8.0e-64` | PI | 1.2e-05 … 2.6e-03 | 9.5e-05 | 0.95 | yes |  | 1 s3, 37 s21, 152 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 60 digits, largest change 5.7e-65) |
| 76 | 1033 | `1.1e-63` | PI | 1.1e-05 … 2.6e-03 | 5.3e-04 | 0.97 | yes |  | 1 s3, 38 s21, 153 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 60 digits, largest change 5.0e-65) |
| 77 | 1081 | `9.8e-64` | PI | 1.1e-05 … 2.7e-03 | 2.0e-04 | 0.95 | yes |  | 1 s3, 40 s21, 160 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 60 digits, largest change 6.0e-65) |
| 78 | 1099 | `8.4e-64` | PI | 9.5e-06 … 2.6e-03 | 2.7e-04 | 0.96 | yes |  | 1 s3, 40 s21, 163 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 60 digits, largest change 5.4e-65) |
| 79 | 1117 | `8.9e-64` | PI | 1.0e-05 … 2.3e-03 | 7.0e-05 | 0.97 | yes |  | 1 s3, 34 s21, 169 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 60 digits, largest change 5.5e-65) |
| 80 | 1129 | `1.3e-63` | PI | 7.8e-06 … 2.1e-03 | 2.3e-04 | 0.98 | yes |  | 1 s3, 34 s21, 171 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 15 digits, largest change 2.5e-15) |
| 81 | 1174 | `1.1e-63` | PI | 8.9e-06 … 2.5e-03 | 2.1e-05 | 0.97 | yes |  | 1 s3, 35 s21, 178 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 60 digits, largest change 5.9e-65) |
| 82 | 1188 | `7.1e-64` | PI | 8.6e-06 … 2.1e-03 | 6.1e-04 | 0.98 | yes |  | 20 s21, 188 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 15 digits, largest change 2.5e-14) |
| 83 | 1222 | `1.0e-63` | PI | 8.1e-06 … 2.3e-03 | 1.7e-04 | 0.97 | yes |  | 1 s3, 35 s21, 186 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 15 digits, largest change 1.3e-13) |
| 84 | 1261 | `9.2e-64` | PI | 7.4e-06 … 1.9e-03 | 4.8e-04 | 0.97 | yes |  | 1 s3, 42 s21, 189 s111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 15 digits, largest change 1.2e-14) |
