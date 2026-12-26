#!/bin/zsh

alias_file="$HOME/.bash_aliases"
filename="alias.txt"

# Create the target file if it doesn't exist yet so grep doesn't fail
touch "$alias_file"

count=0
skipped=0

while IFS= read -r line || [[ -n "$line" ]]; do
    # Skip blank lines and comment lines
    [[ "$line" =~ ^[[:space:]]*(#|$) ]] && echo $line >> $alias_file && continue


    # Extract the alias prefix (everything up to and including '=')
    alias_prefix="${line%%=*}="

    # Check if this alias definition already exists in the file
    if grep -qF "$alias_prefix" "$alias_file"; then
        ((skipped++))
        continue
    fi

    ((count++))
    echo "$line" >> "$alias_file"
done < "$filename"

echo "Added $count aliases (skipped $skipped existing)."

