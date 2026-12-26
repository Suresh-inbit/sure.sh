#!/bin/zsh

script_dir="${0:A:h}"
alias_dir="$script_dir/aliases"
alias_file="${ALIAS_FILE:-$HOME/.aliases}"

if [[ ! -d "$alias_dir" ]]; then
    echo "Error: alias template directory not found: $alias_dir" >&2
    exit 1
fi

templates=("$alias_dir"/*.txt(N))
if (( ${#templates[@]} == 0 )); then
    echo "Error: no alias template files (*.txt) found in $alias_dir" >&2
    exit 1
fi

echo "Available alias templates:"
for i in {1..${#templates[@]}}; do
    name="${templates[$i]:t:r}"
    echo "  $i) $name"
done
echo ""
printf "Select template(s) by number (e.g. 1, or '1 2', or 'all', or 'q' to quit): "
read -r choice

if [[ "$choice" == "q" || -z "$choice" ]]; then
    echo "Cancelled."
    exit 0
fi

selected=()
if [[ "$choice" == "all" ]]; then
    selected=("${templates[@]}")
else
    for token in ${(z)choice}; do
        if [[ ! "$token" =~ ^[0-9]+$ ]] || (( token < 1 || token > ${#templates[@]} )); then
            echo "Error: invalid selection '$token'" >&2
            exit 1
        fi
        selected+=("${templates[$token]}")
    done
fi

# Create the target file if it doesn't exist yet so grep doesn't fail
touch "$alias_file"

total_added=0
total_skipped=0

for filename in "${selected[@]}"; do
    count=0
    skipped=0
    pending_comments=()

    while IFS= read -r line || [[ -n "$line" ]]; do
        # Skip blank lines
        if [[ "$line" =~ ^[[:space:]]*$ ]]; then
            continue
        fi

        # Buffer comment lines so they are only written when a new alias follows
        if [[ "$line" =~ ^[[:space:]]*# ]]; then
            pending_comments+=("$line")
            continue
        fi

        # Extract the alias prefix (everything up to and including '=')
        alias_prefix="${line%%=*}="

        # Check if this alias definition already exists in the file
        if grep -qF "$alias_prefix" "$alias_file"; then
            ((skipped++))
            continue
        fi

        # Write buffered comments before the first newly added alias in this section
        if (( ${#pending_comments[@]} > 0 )); then
            [[ -s "$alias_file" ]] && echo "" >> "$alias_file"
            for comment in "${pending_comments[@]}"; do
                echo "$comment" >> "$alias_file"
            done
            pending_comments=()
        fi

        ((count++))
        echo "$line" >> "$alias_file"
    done < "$filename"

    echo "[${filename:t:r}] Added $count aliases (skipped $skipped existing)."
    ((total_added += count))
    ((total_skipped += skipped))
done

echo "Done. Total added: $total_added (skipped $total_skipped existing) in $alias_file."

# Ensure shell RC files source ~/.aliases
source_line="[ -f ~/.aliases ] && source ~/.aliases"
if [[ -n "${RC_FILES:-}" ]]; then
    rc_files=(${=RC_FILES})
else
    rc_files=("$HOME/.bashrc" "$HOME/.zshrc")
fi

for rc_file in "${rc_files[@]}"; do
    [[ ! -f "$rc_file" ]] && continue
    if grep -qF ".aliases" "$rc_file"; then
        echo "[$rc_file] Already sources .aliases."
    else
        {
            echo ""
            echo "# Load shared aliases"
            echo "$source_line"
        } >> "$rc_file"
        echo "[$rc_file] Added source line for ~/.aliases."
    fi
done

echo "Run 'source ~/.aliases' (or restart your shell) to load the aliases now."

