# SPDX-FileCopyrightText: 2025 Simon Praetorius and contributors
# SPDX-License-Identifier: MIT

# The Julia code of all examples in the README and on the first page of the documentation
readme_examples() = [String(m[1]) for file in ("README.md", joinpath("docs", "src", "index.md"))
  for m in eachmatch(r"```julia\n(.*?)```"s, read(joinpath(@__DIR__, "..", file), String))]
