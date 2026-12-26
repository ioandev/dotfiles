#!/bin/bash

# VS Code extensions for C#: the language server and debugger, and a client for
# the .http files that ASP.NET project templates come with. This is the editor
# that works from the first second; Rider is installed on demand.
# (C# Dev Kit is left out on purpose: it wants a Microsoft account sign-in.)
set -e

if ! command -v code >/dev/null 2>&1; then
    echo "VS Code is not installed; nothing to do."
    exit 0
fi

for extension in ms-dotnettools.csharp humao.rest-client; do
    echo "Installing VS Code extension $extension..."
    code --install-extension "$extension" --force
done

echo "VS Code C# extensions installed."
