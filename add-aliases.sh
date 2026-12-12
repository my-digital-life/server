#!/bin/bash

echo ">>> Installing Kali-style aliases and functions..."

# Remove old alias block if present
sed -i '/# BEGIN KALI ALIASES/,/# END KALI ALIASES/d' "$HOME/.zshrc"

# Append new alias block
cat >> "$HOME/.zshrc" << 'EOF'

# BEGIN KALI ALIASES
# ==========================================
# KALI-STYLE ALIASES
# ==========================================

# Safer file operations
alias cp='cp -i'
alias mv='mv -i'
alias rm='rm -i'

# Better ls
alias ll='ls -alFh'
alias la='ls -A'
alias l='ls -CF'

# Navigation
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# Package Management
alias update='sudo apt update && sudo apt full-upgrade -y'
alias cleanup='sudo apt autoremove -y && sudo apt autoclean'
alias install='sudo apt install'
alias remove='sudo apt remove'
alias search='apt search'

# Networking
alias ports='ss -tulpen'
alias myip='curl -s ifconfig.me'
alias localip='ip -br a'
alias ping='ping -c 3'
alias ii='ip -br a'
alias ipa='ip -br a'

# Disk Usage
alias df='df -h'
alias du='du -h'

# Process Viewing
alias psa='ps auxf'

# Grep Colors
alias grep='grep --color=auto'
alias egrep='egrep --color=auto'
alias fgrep='fgrep --color=auto'

# Convenience
alias cls='clear'
alias reload='source ~/.zshrc'

# ZSH Management
alias zshconfig='nano ~/.zshrc'
alias aliases='nano ~/.zshrc'
alias shell='echo $SHELL'
alias zver='echo $ZSH_VERSION'

# Git Shortcuts
alias gs='git status'
alias ga='git add'
alias gc='git commit'
alias gp='git push'
alias gl='git pull'

# ==========================================
# FUNCTIONS
# ==========================================

# Make directory and enter it
mkcd() {
    mkdir -p "$1" && cd "$1"
}

# Extract most common archive formats
extract() {
    if [ -f "$1" ]; then
        case "$1" in
            *.tar.bz2) tar xjf "$1" ;;
            *.tar.gz)  tar xzf "$1" ;;
            *.bz2)     bunzip2 "$1" ;;
            *.rar)     unrar x "$1" ;;
            *.gz)      gunzip "$1" ;;
            *.tar)     tar xf "$1" ;;
            *.tbz2)    tar xjf "$1" ;;
            *.tgz)     tar xzf "$1" ;;
            *.zip)     unzip "$1" ;;
            *.7z)      7z x "$1" ;;
            *)         echo "Cannot extract '$1'" ;;
        esac
    else
        echo "'$1' is not a valid file"
    fi
}

# Search full ZSH history (case-insensitive) and display match count
hg() {
    history 1 | grep -i --color=auto "$@"
    echo
    echo "Matches: $(history 1 | grep -i -c "$*")"
}

# END KALI ALIASES

EOF

echo
echo "=========================================="
echo "ALIASES INSTALLED"
echo "=========================================="
echo

echo "Syntax check..."
zsh -n "$HOME/.zshrc"

if [ $? -eq 0 ]; then
    echo "✅ Syntax OK"
    echo "Launching Kali-style ZSH..."
    sleep 2
    exec zsh
else
    echo "❌ Syntax error detected in ~/.zshrc"
fi
