#!/usr/bin/env bash
#
# LMLM Unified Development Environment
# Author: Seriki Walter Yakub
# Status: Experimental
# Compatibility: Bash 3.2+
#
# Usage:
#   ./lmlm.sh doctor
#   ./lmlm.sh init my_project
#   ./lmlm.sh setup
#   ./lmlm.sh models
#   ./lmlm.sh run
#   ./lmlm.sh dev
#   ./lmlm.sh test
#   ./lmlm.sh analyze ./my_project
#   ./lmlm.sh prompt "Create a Python function"
#   ./lmlm.sh all
#   ./lmlm.sh --dry-run setup

set -Eeuo pipefail
IFS=$'\n\t'

# --------------------------------------------------
# Configuration
# --------------------------------------------------

LMLM_VERSION="2.0.0"
LMLM_ROOT="${LMLM_ROOT:-$PWD}"
WORKSPACE="${LMLM_WORKSPACE:-$HOME/LMLM}"
VENV_DIR="${LMLM_VENV:-$LMLM_ROOT/.venv}"
MODEL="${LMLM_MODEL:-llama3.2}"
OLLAMA_MODEL="${LMLM_OLLAMA_MODEL:-lmlm:latest}"
MODELFILE="${LMLM_MODELFILE:-$LMLM_ROOT/Modelfile}"
LOG_DIR="${LMLM_LOG_DIR:-$LMLM_ROOT/logs}"
LOG_FILE="$LOG_DIR/lmlm.log"

DRY_RUN=0
QUIET=0

# --------------------------------------------------
# Output
# --------------------------------------------------

info() {
    printf '\033[1;34m[LMLM]\033[0m %s\n' "$*"
}

success() {
    printf '\033[1;32m[OK]\033[0m %s\n' "$*"
}

warn() {
    printf '\033[1;33m[WARN]\033[0m %s\n' "$*" >&2
}

error() {
    printf '\033[1;31m[ERROR]\033[0m %s\n' "$*" >&2
}

# --------------------------------------------------
# Logging and error handling
# --------------------------------------------------

setup_logging() {
    mkdir -p "$LOG_DIR"
}

log() {
    local timestamp
    timestamp="$(date '+%Y-%m-%d %H:%M:%S')"

    printf '[%s] %s\n' "$timestamp" "$*" >> "$LOG_FILE"
}

on_error() {
    local code="$?"
    local line="${1:-unknown}"

    error "Execution failed at line $line (exit $code)"
    log "ERROR line=$line exit=$code"
    exit "$code"
}

trap 'on_error $LINENO' ERR

# --------------------------------------------------
# Execution wrapper
# --------------------------------------------------

execute() {
    if [ "$DRY_RUN" -eq 1 ]; then
        printf '[DRY-RUN]'
        printf ' %s' "$@"
        printf '\n'
        return 0
    fi

    "$@"
}

require_command() {
    if ! command -v "$1" >/dev/null 2>&1; then
        error "Required command not found: $1"
        return 1
    fi
}

optional_command() {
    command -v "$1" >/dev/null 2>&1
}

# --------------------------------------------------
# Environment diagnostics
# --------------------------------------------------

doctor() {
    info "LMLM Environment Diagnostics"
    printf '\n'

    for tool in bash git python3 pip3 ollama ruby npm; do
        if optional_command "$tool"; then
            printf '[FOUND] %-12s %s\n' "$tool" \
                "$(command -v "$tool")"
        else
            printf '[MISSING] %s\n' "$tool"
        fi
    done

    printf '\n'

    info "Runtime information"
    printf 'Bash: %s\n' "$BASH_VERSION"
    printf 'OS: %s\n' "$(uname -s)"
    printf 'Architecture: %s\n' "$(uname -m)"
    printf 'Workspace: %s\n' "$WORKSPACE"

    if optional_command ollama; then
        ollama --version || true
    fi

    success "Diagnostics completed"
}

# --------------------------------------------------
# Workspace initialization
# --------------------------------------------------

init_project() {
    local project="${1:-my_project}"
    local target="$WORKSPACE/$project"

    case "$project" in
        ""|/*|*../*|../*|..)
            error "Invalid project name"
            return 1
            ;;
    esac

    if [ -e "$target" ]; then
        warn "Project already exists: $target"
        return 0
    fi

    info "Initializing $project"

    execute mkdir -p \
        "$target/src" \
        "$target/tests" \
        "$target/docs" \
        "$target/scripts" \
        "$target/models"

    if [ "$DRY_RUN" -eq 0 ]; then
        cat > "$target/README.md" <<EOF
# $project

LMLM Multi-language Project

Author: Seriki Walter Yakub

Status: Experimental
EOF

        cat > "$target/.gitignore" <<'EOF'
.venv/
__pycache__/
*.pyc
.env
.env.*
!.env.example
logs/
.DS_Store
EOF
    fi

    success "Project initialized: $target"
}

# --------------------------------------------------
# Python environment
# --------------------------------------------------

setup_python() {
    require_command python3

    info "Setting up Python environment"

    execute python3 -m venv "$VENV_DIR"

    if [ "$DRY_RUN" -eq 1 ]; then
        return 0
    fi

    # Activate the correct environment.
    # shellcheck disable=SC1091
    . "$VENV_DIR/bin/activate"

    python -m pip install --upgrade pip

    if [ -f "$LMLM_ROOT/requirements.txt" ]; then
        python -m pip install -r "$LMLM_ROOT/requirements.txt"
    else
        warn "requirements.txt not found; skipping dependencies"
    fi

    success "Python environment ready"
}

# --------------------------------------------------
# Ollama model configuration
# --------------------------------------------------

create_modelfile() {
    if [ -f "$MODELFILE" ]; then
        info "Existing Modelfile preserved"
        return 0
    fi

    if [ "$DRY_RUN" -eq 1 ]; then
        info "Would create $MODELFILE"
        return 0
    fi

    cat > "$MODELFILE" <<'EOF'
FROM llama3.2

PARAMETER temperature 0.3
PARAMETER num_ctx 4096

SYSTEM """
You are LMLM, an intelligent multimodal AI assistant.

Your responsibilities include:
- Software engineering.
- Scientific computing.
- Mathematical reasoning.
- Data science and analysis.
- Multilingual programming.
- AI model development.

Requirements:
- Prioritize security and maintainability.
- Explain technical reasoning.
- Distinguish verified information from assumptions.
- Never fabricate execution results.
- Produce clean, documented code.
"""
EOF

    success "Modelfile created"
}

setup_models() {
    require_command ollama

    info "Preparing Ollama model"

    execute ollama pull "$MODEL"

    if [ "$DRY_RUN" -eq 1 ]; then
        execute ollama create "$OLLAMA_MODEL" -f "$MODELFILE"
        return 0
    fi

    create_modelfile

    ollama create "$OLLAMA_MODEL" -f "$MODELFILE"

    success "Local model created: $OLLAMA_MODEL"
    info "Remote model publishing is intentionally disabled."
}

run_model() {
    require_command ollama

    info "Starting LMLM inference"

    execute ollama run "$OLLAMA_MODEL"
}

# --------------------------------------------------
# LMLM command integration
# --------------------------------------------------

run_lmlm() {
    require_command lmlm
    execute lmlm run
}

run_dev() {
    require_command lmlmxtend
    execute lmlmxtend dev
}

run_tests() {
    if optional_command lmlmodel; then
        execute lmlmodel test
    elif [ -f "$LMLM_ROOT/pytest.ini" ] || \
         [ -d "$LMLM_ROOT/tests" ]; then
        require_command python3
        execute python3 -m pytest "$LMLM_ROOT/tests"
    else
        error "No recognized LMLM test runner found"
        return 1
    fi
}

analyze_project() {
    local target="${1:-.}"

    if [ ! -e "$target" ]; then
        error "Target does not exist: $target"
        return 1
    fi

    require_command lmlm
    execute lmlm analyze "$target"
}

generate_prompt() {
    local prompt="${1:-}"

    if [ -z "$prompt" ]; then
        error "Usage: lmlm.sh prompt 'your prompt'"
        return 1
    fi

    require_command lmlm
    execute lmlm prompt "$prompt"
}

# --------------------------------------------------
# Git workspace inspection
# --------------------------------------------------

git_status() {
    require_command git

    if [ -d "$LMLM_ROOT/.git" ]; then
        info "Repository status"
        execute git -C "$LMLM_ROOT" status --short
    else
        warn "LMLM_ROOT is not a Git repository"
    fi
}

# --------------------------------------------------
# Unified setup
# --------------------------------------------------

setup_all() {
    info "Starting LMLM setup"

    doctor
    setup_python

    if optional_command ollama; then
        setup_models
    else
        warn "Ollama not installed; skipping model setup"
    fi

    success "LMLM setup completed"
}

run_all() {
    info "Starting main LMLM workflow"

    run_lmlm
    run_dev
    run_tests

    success "Main workflow completed"
}

# --------------------------------------------------
# CLI argument parser
# --------------------------------------------------

main() {
    setup_logging

    while [ "$#" -gt 0 ]; do
        case "$1" in
            --dry-run)
                DRY_RUN=1
                shift
                ;;
            --quiet)
                QUIET=1
                shift
                ;;
            *)
                break
                ;;
        esac
    done

    local command="${1:-help}"
    shift || true

    case "$command" in
        doctor)
            doctor
            ;;
        init)
            init_project "${1:-my_project}"
            ;;
        setup)
            setup_all
            ;;
        python)
            setup_python
            ;;
        models)
            setup_models
            ;;
        run)
            run_lmlm
            ;;
        model)
            run_model
            ;;
        dev)
            run_dev
            ;;
        test)
            run_tests
            ;;
        analyze)
            analyze_project "${1:-.}"
            ;;
        prompt)
            generate_prompt "${1:-}"
            ;;
        git)
            git_status
            ;;
        all)
            run_all
            ;;
        help|--help|-h)
            cat <<'EOF'
LMLM Unified Development CLI

Commands:
  doctor       Inspect development environment
  init         Initialize a project
  setup        Configure Python and Ollama
  python       Set up Python environment
  models       Build local Ollama model
  model        Run local Ollama model
  run          Execute LMLM
  dev          Execute LMLM Extend
  test         Execute model tests
  analyze      Analyze project scripts
  prompt       Generate code from a prompt
  git          Inspect repository status
  all          Run main workflow
  help         Display help

Options:
  --dry-run    Preview supported commands
  --quiet      Reserved for future quiet logging
EOF
            ;;
        *)
            error "Unknown command: $command"
            return 2
            ;;
    esac
}

main "$@"
