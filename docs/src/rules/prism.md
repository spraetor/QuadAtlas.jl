# Prism Rules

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
[symmetry orbits](../orbits.md#Prism).

| Degree | Points | Accuracy | Quality | Weights | Margin | E | Symmetric | Family | Orbits | First publication | Found in |
| ---: | ---: | ---: | :---: | :---: | ---: | ---: | :---: | :--- | :--- | :--- | :--- |
| 1 | 1 | `0` | PI | 1.0e+00 … 1.0e+00 | 3.3e-01 | 1.00 | – |  | 1 s3 | [WV15](@cite) | [WV15](@cite) (published) |
| 2 | 5 | `4.1e-64` | PB | 1.7e-01 … 2.2e-01 | 0 | 0.50 | – |  | 1 s3_pm, 1 s21 | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 3.5e-34) |
| 3 | 8 | `2.8e-64` | PI | 9.2e-02 … 2.2e-01 | 2.4e-06 | 0.62 | – |  | 1 s3_pm, 1 s111 | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.4e-34) |
| 4 | 11 | `7.8e-64` | PI | 6.2e-02 … 1.4e-01 | 6.3e-02 | 0.80 | – |  | 1 s3_pm, 1 s21, 1 s21_pm | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 3.1e-34) |
| 5 | 16 | `4.4e-64` | PI | 4.6e-02 … 1.8e-01 | 2.5e-02 | 0.88 | – |  | 1 s3, 1 s21, 2 s21_pm | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 6.1e-34) |
| 6 | 28 | `3.5e-64` | PI | 1.3e-02 … 7.8e-02 | 9.2e-03 | 0.75 | – |  | 2 s3_pm, 2 s21, 1 s21_pm, 1 s111_pm | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 5.6e-34) |
| 7 | 35 | `3.9e-64` | PI | 6.1e-03 … 3.9e-02 | 8.3e-03 | 0.86 | – |  | 1 s3_pm, 1 s21, 2 s21_pm, 1 s111, 1 s111_pm | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 2.8e-34) |
| 8 | 46 | `7.7e-64` | PI | 7.1e-03 … 5.3e-02 | 8.6e-03 | 0.90 | – |  | 2 s3_pm, 2 s21, 4 s21_pm, 1 s111_pm | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.6e-34) |
| 9 | 60 | `7.0e-64` | PI | 3.0e-03 … 4.8e-02 | 1.1e-03 | 0.92 | – |  | 1 s3, 1 s3_pm, 1 s21, 6 s21_pm, 1 s111, 1 s111_pm | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 5.0e-34) |
| 10 | 85 | `3.0e-64` | PB | 7.8e-04 … 3.2e-02 | 0 | 0.84 | – |  | 2 s3_pm, 3 s21, 5 s21_pm, 1 s111, 3 s111_pm | [WV15](@cite) | [WV15](@cite) (refined from 33 digits, largest change 4.6e-34) |
