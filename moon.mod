name = "mizchi/sqlite"

version = "0.3.1"

license = "MIT"

preferred_target = "native"

supported_targets = "native+js"

options(
  "link-flags": [ "-js-format", "esm" ],
)
