# Tetrahedron Rules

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
[symmetry orbits](../orbits.md#Tetrahedron).

| Degree | Points | Accuracy | Quality | Weights | Margin | E | Symmetric | Family | Orbits | First publication | Found in |
| ---: | ---: | ---: | :---: | :---: | ---: | ---: | :---: | :--- | :--- | :--- | :--- |
| 1 | 1 | `0` | PI | 1.0e+00 … 1.0e+00 | 2.5e-01 | 1.00 | yes |  | 1 s4 | [Str71](@cite) | [WV15](@cite) (published), [WHZ26](@cite) (published) |
| 2 | 4 | `4.5e-64` | PI | 2.5e-01 … 2.5e-01 | 1.4e-01 | 0.62 | yes |  | 1 s31 | [Str71](@cite) | [WV15](@cite) (refined from 33 digits, largest change 1.9e-34), [WHZ26](@cite) (published) |
| 3 | 8 | `7.9e-64` | PI | 1.1e-01 … 1.4e-01 | 1.6e-02 | 0.62 | yes |  | 2 s31 | [WV15](@cite) | [WV15](@cite) (refined from 38 digits, largest change 1.5e-39) |
| 3 | 8 | `9.6e-64` | PI | 9.6e-02 … 1.5e-01 | 1.7e-02 | 0.62 | yes |  | 2 s31 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 126 digits, largest change 6.1e-65) |
| 4 | 14 | `1.1e-63` | PI | 6.0e-02 … 8.1e-02 | 7.2e-02 | 0.62 | yes |  | 2 s31, 1 s22 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 5 | 14 | `9.4e-65` | PI | 4.3e-02 … 1.1e-01 | 4.6e-02 | 1.00 | yes |  | 2 s31, 1 s22 | [WV15](@cite) | [WV15](@cite) (refined in 256-bit BigFloat), [WHZ26](@cite) (published) |
| 6 | 24 | `2.1e-65` | PI | 1.0e-02 … 5.5e-02 | 3.3e-02 | 0.88 | yes |  | 3 s31, 1 s211 | [WV15](@cite) | [WV15](@cite) (refined in 256-bit BigFloat), [WHZ26](@cite) (published) |
| 7 | 35 | `6.3e-65` | PI | 8.1e-03 … 9.5e-02 | 2.1e-02 | 0.86 | yes |  | 1 s4, 1 s31, 1 s22, 2 s211 | [WV15](@cite) | [WV15](@cite) (refined in 256-bit BigFloat), [WHZ26](@cite) (published) |
| 8 | 46 | `9.2e-64` | PI | 6.4e-03 … 5.5e-02 | 1.0e-02 | 0.90 | yes |  | 4 s31, 1 s22, 2 s211 | [ZCL09](@cite) | [ZCL09](@cite) (refined from 33 digits, largest change 4.3e-35) |
| 8 | 46 | `7.6e-64` | PI | 7.2e-03 … 5.2e-02 | 7.9e-03 | 0.90 | yes |  | 4 s31, 1 s22, 2 s211 | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.9e-34) |
| 8 | 46 | `3.1e-64` | PI | 8.8e-04 … 5.9e-02 | 5.5e-03 | 0.90 | yes |  | 4 s31, 1 s22, 2 s211 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 9 | 59 | `1.7e-63` | PI | 6.4e-05 … 5.8e-02 | 6.2e-10 | 0.93 | yes |  | 1 s4, 4 s31, 1 s22, 3 s211 | [WV15](@cite) | [WV15](@cite) (refined from 38 digits, largest change 2.1e-39) |
| 9 | 61 | `5.3e-64` | PI | 5.8e-03 … 4.3e-02 | 3.8e-04 | 0.90 | yes |  | 1 s4, 3 s31, 2 s22, 3 s211 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 10 | 79 | `4.2e-64` | PI | 3.2e-04 … 4.5e-02 | 3.6e-03 | 0.91 | yes |  | 1 s4, 3 s31, 1 s22, 5 s211 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 10 | 81 | `5.4e-64` | PI | 3.6e-04 … 4.7e-02 | 6.1e-03 | 0.88 | yes |  | 1 s4, 2 s31, 6 s211 | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 3.7e-33) |
| 11 | 100 | `7.2e-64` | PI | 1.7e-03 … 3.0e-02 | 1.6e-02 | 0.91 | yes |  | 4 s31, 5 s211, 1 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 12 | 124 | `6.5e-64` | PI | 6.7e-04 … 2.6e-02 | 6.7e-03 | 0.92 | yes |  | 4 s31, 2 s22, 6 s211, 1 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 13 | 145 | `1.2e-63` | PI | 6.7e-04 … 2.8e-02 | 8.1e-03 | 0.97 | yes |  | 1 s4, 3 s31, 2 s22, 8 s211, 1 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 14 | 181 | `1.0e-63` | PI | 4.8e-04 … 2.2e-02 | 1.3e-03 | 0.94 | yes |  | 1 s4, 6 s31, 2 s22, 8 s211, 2 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 14 | 236 | `9.2e-64` | PI | 3.9e-04 … 2.0e-02 | 3.6e-03 | 0.72 | yes |  | 5 s31, 4 s211, 7 s1111 | [ZCL09](@cite) | [ZCL09](@cite) (refined from 33 digits, largest change 5.0e-35) |
| 15 | 216 | `9.3e-64` | PI | 7.6e-05 … 1.5e-02 | 2.5e-03 | 0.94 | yes |  | 6 s31, 2 s22, 9 s211, 3 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 16 | 259 | `5.6e-64` | PI | 2.2e-04 … 1.4e-02 | 5.8e-05 | 0.94 | yes |  | 1 s4, 6 s31, 3 s22, 14 s211, 2 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 17 | 299 | `8.6e-64` | PI | 2.8e-04 … 1.5e-02 | 1.5e-03 | 0.95 | yes |  | 1 s4, 4 s31, 3 s22, 14 s211, 4 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 18 | 370 | `6.8e-64` | PI | 1.0e-04 … 8.7e-03 | 1.1e-03 | 0.90 | yes |  | 4 s31, 3 s22, 16 s211, 6 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 19 | 408 | `1.2e-63` | PI | 1.3e-04 … 7.4e-03 | 3.7e-03 | 0.94 | yes |  | 6 s31, 2 s22, 17 s211, 7 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 20 | 469 | `1.0e-63` | PI | 1.6e-04 … 7.5e-03 | 2.2e-03 | 0.94 | yes |  | 1 s4, 6 s31, 2 s22, 20 s211, 8 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 21 | 540 | `8.1e-64` | PI | 1.1e-04 … 7.5e-03 | 2.5e-03 | 0.94 | yes |  | 6 s31, 2 s22, 20 s211, 11 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 22 | 616 | `1.1e-63` | PI | 4.4e-05 … 6.5e-03 | 1.5e-03 | 0.93 | yes |  | 7 s31, 2 s22, 24 s211, 12 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 23 | 706 | `8.3e-64` | PI | 8.1e-05 … 5.0e-03 | 1.2e-03 | 0.92 | yes |  | 4 s31, 3 s22, 26 s211, 15 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (published) |
| 24 | 756 | `8.7e-64` | PI | 9.0e-06 … 4.4e-03 | 1.0e-03 | 0.97 | yes |  | 9 s31, 4 s22, 30 s211, 14 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.0e-65) |
| 25 | 904 | `6.6e-64` | PI | 3.3e-05 … 4.0e-03 | 4.1e-04 | 0.91 | yes |  | 7 s31, 4 s22, 33 s211, 19 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.7e-65) |
| 26 | 992 | `6.9e-64` | PI | 1.3e-05 … 4.3e-03 | 8.0e-04 | 0.92 | yes |  | 5 s31, 2 s22, 36 s211, 22 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 62 digits, largest change 5.1e-65) |
| 27 | 1148 | `1.5e-63` | PI | 5.5e-06 … 3.3e-03 | 1.5e-04 | 0.88 | yes |  | 8 s31, 4 s22, 41 s211, 25 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.8e-65) |
| 28 | 1200 | `7.7e-64` | PI | 4.9e-06 … 3.3e-03 | 2.0e-04 | 0.94 | yes |  | 6 s31, 4 s22, 44 s211, 26 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.0e-65) |
| 29 | 1405 | `7.4e-64` | PI | 6.4e-06 … 3.0e-03 | 1.6e-04 | 0.88 | yes |  | 1 s4, 6 s31, 2 s22, 46 s211, 34 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 62 digits, largest change 5.8e-65) |
| 30 | 1564 | `1.3e-63` | PI | 1.1e-05 … 2.1e-03 | 1.1e-03 | 0.87 | yes |  | 4 s31, 41 s211, 44 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 61 digits, largest change 5.5e-65) |
| 31 | 1667 | `1.1e-63` | PI | 9.4e-06 … 2.8e-03 | 1.5e-04 | 0.90 | yes |  | 1 s4, 7 s31, 5 s22, 52 s211, 41 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 29 digits, largest change 7.5e-33) |
| 32 | 1768 | `1.0e-63` | PI | 1.2e-05 … 2.4e-03 | 5.4e-04 | 0.93 | yes |  | 7 s31, 6 s22, 58 s211, 42 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 29 digits, largest change 5.4e-33) |
| 33 | 1913 | `9.8e-64` | PI | 1.2e-05 … 2.0e-03 | 2.8e-05 | 0.93 | yes |  | 1 s4, 10 s31, 4 s22, 62 s211, 46 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 29 digits, largest change 5.2e-33) |
| 34 | 2175 | `8.1e-64` | PI | 6.8e-06 … 1.9e-03 | 6.5e-05 | 0.89 | yes |  | 1 s4, 11 s31, 5 s22, 63 s211, 56 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 29 digits, largest change 5.8e-33) |
| 35 | 2352 | `8.4e-64` | PI | 5.2e-06 … 1.7e-03 | 3.8e-04 | 0.90 | yes |  | 12 s31, 6 s22, 71 s211, 59 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 29 digits, largest change 6.2e-33) |
| 36 | 2652 | `7.5e-64` | PI | 4.4e-06 … 1.4e-03 | 1.0e-04 | 0.86 | yes |  | 12 s31, 6 s22, 78 s211, 68 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 29 digits, largest change 6.3e-33) |
| 37 | 2671 | `6.9e-64` | PI | 6.3e-06 … 1.4e-03 | 1.5e-04 | 0.92 | yes |  | 1 s4, 9 s31, 3 s22, 84 s211, 67 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 29 digits, largest change 6.2e-33) |
| 38 | 3296 | `1.1e-63` | PI | 3.1e-06 … 1.0e-03 | 1.0e-04 | 0.81 | yes |  | 8 s31, 78 s211, 97 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 29 digits, largest change 5.9e-33) |
| 39 | 3436 | `9.6e-64` | PI | 2.8e-06 … 7.4e-04 | 4.5e-05 | 0.84 | yes |  | 10 s31, 77 s211, 103 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 29 digits, largest change 6.0e-33) |
| 40 | 3815 | `9.5e-64` | PI | 2.9e-06 … 1.1e-03 | 8.8e-07 | 0.81 | yes |  | 1 s4, 16 s31, 7 s22, 121 s211, 94 s1111 | [WHZ26](@cite) | [WHZ26](@cite) (refined from 29 digits, largest change 5.5e-33) |
