# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# The Julia code of all examples in the README and in the documentation. The examples of the tutorial are run when the documentation is built
readme_examples() = [String(m[1]) for file in ("README.md", (joinpath("docs", "src", name) for name in ("generate.md", "database.md"))...)
  for m in eachmatch(r"```julia\n(.*?)```"s, read(joinpath(@__DIR__, "..", file), String))]
