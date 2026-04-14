root <- Sys.getenv("DEMO_PROJECT_ROOT", unset = normalizePath(file.path("..", ".."), winslash = "/", mustWork = FALSE))
source(file.path(root, "tests", "helpers", "setup.R"))
