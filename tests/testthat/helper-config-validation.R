demo_static_call_name <- function(call) {
  if (!is.call(call)) {
    return(NA_character_)
  }
  fun <- call[[1]]
  if (is.symbol(fun)) {
    return(as.character(fun))
  }
  if (is.call(fun) && demo_static_call_name(fun) %in% c("::", ":::")) {
    return(as.character(fun[[3]]))
  }
  NA_character_
}

demo_static_is_setup_project_call <- function(expr) {
  is.call(expr) && identical(demo_static_call_name(expr), "setupProject")
}

demo_static_is_safe_expr <- function(expr) {
  if (is.atomic(expr) || is.null(expr) || is.symbol(expr)) {
    return(TRUE)
  }
  if (!is.call(expr)) {
    return(FALSE)
  }

  fun <- demo_static_call_name(expr)
  allowed <- c(
    "{", "(", "if", ":", "[", "[[", "$",
    "+", "-", "*", "/", "==", "!=", "<", "<=", ">", ">=",
    "!", "&", "&&", "|", "||",
    "c", "list", "paste", "paste0", "file.path", "ifelse", "is", "as.character"
  )
  if (!fun %in% allowed) {
    return(FALSE)
  }
  all(vapply(as.list(expr[-1]), demo_static_is_safe_expr, logical(1)))
}

demo_static_eval_if_safe <- function(expr, env) {
  if (!demo_static_is_safe_expr(expr)) {
    return(NULL)
  }
  eval(expr, envir = env)
}

demo_static_as_block <- function(expr) {
  if (is.call(expr) && identical(demo_static_call_name(expr), "{")) {
    as.list(expr[-1])
  } else {
    list(expr)
  }
}

demo_static_setup_env <- function() {
  env <- new.env(parent = baseenv())
  env$scratchPath <- "~/scratch"
  env$user <- function(...) FALSE
  env$is <- methods::is
  env
}

demo_static_assignment_name <- function(expr) {
  if (!is.call(expr) || !demo_static_call_name(expr) %in% c("<-", "=")) {
    return(NA_character_)
  }
  lhs <- expr[[2]]
  if (is.symbol(lhs)) {
    as.character(lhs)
  } else {
    NA_character_
  }
}

demo_static_collect_setup_calls <- function(block, env) {
  configs <- list()

  for (expr in demo_static_as_block(block)) {
    if (demo_static_is_setup_project_call(expr)) {
      configs[[length(configs) + 1]] <- list(call = expr, env = as.list(env, all.names = TRUE))
      next
    }

    if (is.call(expr) && identical(demo_static_call_name(expr), "for")) {
      loop_var <- as.character(expr[[2]])
      loop_values <- demo_static_eval_if_safe(expr[[3]], env)
      if (length(loop_values)) {
        assign(loop_var, loop_values[[1]], envir = env)
        configs <- c(configs, demo_static_collect_setup_calls(expr[[4]], env))
      }
      next
    }

    target <- demo_static_assignment_name(expr)
    if (!is.na(target)) {
      if (demo_static_is_setup_project_call(expr[[3]])) {
        configs[[length(configs) + 1]] <- list(call = expr[[3]], env = as.list(env, all.names = TRUE))
        next
      }
      value <- tryCatch(demo_static_eval_if_safe(expr[[3]], env), error = function(e) NULL)
      if (!is.null(value)) {
        assign(target, value, envir = env)
      }
      next
    }
  }

  configs
}

demo_static_call_arg <- function(call, name) {
  args <- as.list(call[-1])
  arg_names <- names(args)
  if (is.null(arg_names) || !name %in% arg_names) {
    return(NULL)
  }
  args[[which(arg_names == name)[1]]]
}

demo_static_eval_runner_arg <- function(call, name, env) {
  expr <- demo_static_call_arg(call, name)
  if (is.null(expr)) {
    return(NULL)
  }
  demo_static_eval_if_safe(expr, env)
}

demo_static_module_name <- function(module_ref) {
  module_ref <- sub("@.*$", "", module_ref)
  sub("^.*/", "", module_ref)
}

demo_static_extract_runme_configs <- function(root = demo_project_root()) {
  exprs <- parse(file.path(root, "runMe.R"), keep.source = FALSE)
  env <- demo_static_setup_env()
  raw_configs <- demo_static_collect_setup_calls(as.call(c(as.name("{"), as.list(exprs))), env)

  lapply(raw_configs, function(config) {
    call_env <- list2env(config$env, parent = baseenv())
    call <- config$call

    paths <- demo_static_eval_runner_arg(call, "paths", call_env)
    assign("paths", paths, envir = call_env)
    times <- demo_static_eval_runner_arg(call, "times", call_env)
    assign("times", times, envir = call_env)
    modules <- demo_static_eval_runner_arg(call, "modules", call_env)
    assign("modules", modules, envir = call_env)
    params <- demo_static_eval_runner_arg(call, "params", call_env)

    list(
      call = call,
      modules = demo_static_module_name(modules),
      module_refs = modules,
      paths = paths,
      times = times,
      params = params,
      runName = get("runName", envir = call_env),
      hashNum = get("hashNum", envir = call_env)
    )
  })
}

demo_static_bindrows <- function(...) {
  rows <- list(...)
  rows <- rows[!vapply(rows, is.null, logical(1))]
  if (!length(rows)) {
    return(data.frame())
  }
  do.call(rbind, rows)
}

demo_static_define_parameter <- function(paramName = NULL, paramClass = NULL, value = NULL,
                                         min = NULL, max = NULL, desc = NULL,
                                         name = NULL, class = NULL, default = NULL, ...) {
  if (is.null(paramName)) {
    paramName <- name
  }
  if (is.null(paramClass)) {
    paramClass <- class
  }
  data.frame(
    paramName = as.character(paramName),
    paramClass = as.character(paramClass),
    stringsAsFactors = FALSE
  )
}

demo_static_expects_input <- function(objectName, objectClass = NA_character_, desc = NULL,
                                      sourceURL = NA_character_, ...) {
  data.frame(
    objectName = as.character(objectName),
    objectClass = as.character(objectClass),
    sourceURL = as.character(sourceURL)[1],
    stringsAsFactors = FALSE
  )
}

demo_static_creates_output <- function(objectName, objectClass = NA_character_, desc = NULL, ...) {
  data.frame(
    objectName = as.character(objectName),
    objectClass = as.character(objectClass),
    stringsAsFactors = FALSE
  )
}

demo_static_parse_module_metadata <- function(module, root = demo_project_root()) {
  module_file <- file.path(root, "modules", module, paste0(module, ".R"))
  metadata <- NULL
  env <- new.env(parent = baseenv())

  env$sim <- list()
  env$Paths <- list(inputPath = "inputs", outputPath = "outputs")
  env$start <- function(sim) 2011
  env$end <- function(sim) 2051
  env$defineModule <- function(sim, metadata_list) {
    metadata <<- metadata_list
    invisible(metadata_list)
  }
  env$bindrows <- demo_static_bindrows
  env$defineParameter <- demo_static_define_parameter
  env$expectsInput <- demo_static_expects_input
  env$createsOutput <- demo_static_creates_output
  env$data.table <- data.table::data.table

  sys.source(module_file, envir = env, chdir = TRUE)
  metadata
}

demo_static_module_metadata <- function(root = demo_project_root()) {
  stats::setNames(lapply(demo_modules, demo_static_parse_module_metadata, root = root), demo_modules)
}

demo_static_declared_outputs_before <- function(metadata, module_index) {
  if (module_index <= 1) {
    return(character())
  }
  unique(unlist(lapply(metadata[seq_len(module_index - 1)], function(md) {
    if (is.null(md$outputObjects) || !nrow(md$outputObjects)) {
      character()
    } else {
      md$outputObjects$objectName
    }
  }), use.names = FALSE))
}

demo_static_declared_outputs_all <- function(metadata) {
  unique(unlist(lapply(metadata, function(md) {
    if (is.null(md$outputObjects) || !nrow(md$outputObjects)) {
      character()
    } else {
      md$outputObjects$objectName
    }
  }), use.names = FALSE))
}

demo_static_setup_object_args <- function(call) {
  setup_args <- names(as.list(call[-1]))
  runner_args <- c(
    "runName", "paths", "modules", "options", "times", "functions", "params",
    "packages", "useGit", "loadOrder", "authorizeGDrive"
  )
  setup_args[!is.na(setup_args) & nzchar(setup_args) & !setup_args %in% runner_args]
}

demo_static_module_has_default_input_loader <- function(root, module, object_name) {
  module_file <- file.path(root, "modules", module, paste0(module, ".R"))
  lines <- readLines(module_file, warn = FALSE)
  any(grepl(sprintf('suppliedElsewhere\\(object = "%s"', object_name), lines, fixed = FALSE))
}

demo_static_param_supplies_input <- function(params, object_name) {
  any(vapply(params, function(module_params) {
    is.list(module_params) && object_name %in% names(module_params)
  }, logical(1)))
}

demo_static_gitmodule_paths <- function(root = demo_project_root()) {
  lines <- readLines(file.path(root, ".gitmodules"), warn = FALSE)
  sub("^\\s*path\\s*=\\s*", "", grep("^\\s*path\\s*=", lines, value = TRUE))
}
