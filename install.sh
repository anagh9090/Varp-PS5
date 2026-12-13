#!/usr/bin/env bash
set -uo pipefail

# --- Colors & Formatting ---
if [[ -t 1 ]] && command -v tput >/dev/null 2>&1 && [[ "$(tput colors 2>/dev/null || echo 0)" -ge 8 ]]; then
  RESET=$'\033[0m'
  BOLD=$'\033[1m'
  DIM=$'\033[2m'
  RED=$'\033[31m'
  GREEN=$'\033[32m'
  YELLOW=$'\033[33m'
  BLUE=$'\033[34m'
  CYAN=$'\033[36m'
else
  RESET="" BOLD="" DIM="" RED="" GREEN="" YELLOW="" BLUE="" CYAN=""
fi

info() { printf '%s[INFO]%s %s\n' "${CYAN}${BOLD}" "${RESET}" "$1"; }
ok()   { printf '%s[ OK ]%s %s\n' "${GREEN}${BOLD}" "${RESET}" "$1"; }
warn() { printf '%s[WARN]%s %s\n' "${YELLOW}${BOLD}" "${RESET}" "$1"; }
err()  { printf '%s[ERR ]%s %s\n' "${RED}${BOLD}" "${RESET}" "$1" >&2; }
step() { printf '\n%s==> %s%s\n' "${BLUE}${BOLD}" "$1" "${RESET}"; }
pad()  { printf '\n%.0s' {1..4}; }

banner() {
  printf '%s%s' "${CYAN}${BOLD}" "${RESET}"
  printf '%s========================================%s\n' "${CYAN}" "${RESET}"
  printf '%s  Installing Varp - GTA VI Launcher%s\n' "${BOLD}" "${RESET}"
  printf '%s  By Anagh Barnwal (fork of larp<-VIctory)%s\n' "${DIM}" "${RESET}"
  printf '%s========================================%s\n\n' "${CYAN}" "${RESET}"
}


check_git() {
  step "Checking prerequisites"
  if command -v git >/dev/null 2>&1; then
    ok "Git found, continuing..."
    sleep 0.5
    return 0
  fi

  err "git not found. Install it first:"
  case "$(uname -s)" in
    Linux)
      if   command -v apt-get >/dev/null 2>&1; then printf '  %ssudo apt install git -y%s\n' "${YELLOW}" "${RESET}" >&2
      elif command -v dnf     >/dev/null 2>&1; then printf '  %ssudo dnf install git%s\n' "${YELLOW}" "${RESET}" >&2
      elif command -v pacman  >/dev/null 2>&1; then printf '  %ssudo pacman -S git%s\n' "${YELLOW}" "${RESET}" >&2
      elif command -v zypper  >/dev/null 2>&1; then printf '  %ssudo zypper install git%s\n' "${YELLOW}" "${RESET}" >&2
      else printf '  %sInstall the git package for your distro%s\n' "${YELLOW}" "${RESET}" >&2
      fi
      ;;
  esac
  exit 1
}

prompt_install_dir() {
  step "Target directory"
  local probe_file
  local dir_input="/home/vice/Game/"

  if [[ -z "${dir_input}" ]]; then
    err "Directory path cannot be empty."
    exit 1
  fi

  mkdir -p "${dir_input}" 2>/dev/null || true
  probe_file="${dir_input}/.varp_write_test.$$"

  if ! touch "${probe_file}" 2>/dev/null; then
    err "Directory not writable, exiting."
    exit 1
  fi
  rm -f "${probe_file}"

  ok "Directory writable! Continuing..."
  TO_DIR_PATH="${dir_input}"
}

main() {
  banner
  check_git
  prompt_install_dir

  step "Cloning repository"
  cd "${TO_DIR_PATH}"
  git clone https://github.com/anagh9090/Varp-PS5.git
  cd Varp

  info "Continuing..."
  sleep 0.5

  step "Running setup"
  ./linux/setup.sh
  pad
  sleep 0.5

  step "Game assets"
  local d_c=""
  warn "Downloading assets (this part can be illegal)."

  if ! ./linux/game.sh; then
    err "Downloading failed."
    exit 1
  fi

  ok "Downloading assets completed successfully!"
  sleep 0.5
  pad

  cp linux/linux.env /home/vice/linux.env
  sleep 0.5
  pad
  

  printf '%s%sNow you can run the game. Remember that it may not run! Your gameplay may vary. Good Luck!!!%s\n' "${GREEN}${BOLD}" "" "${RESET}"
}

main "$@"
