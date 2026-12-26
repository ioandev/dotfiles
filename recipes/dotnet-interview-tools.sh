#!/bin/bash

# What a .NET task reaches for in its first minutes, made ready ahead of time:
#   - dotnet-ef, the Entity Framework command line
#   - the HTTPS development certificate, trusted where Linux allows it
#   - a warm NuGet cache: every installed SDK builds its own project templates
#     once, and the packages that tasks usually reference are downloaded, so the
#     first build of a real task does not start with a download
#
# The cache takes about 3 GB (~/.nuget/packages). What it saves is small on a
# good connection (restoring EF Core, xunit and Moq from nothing took 8 seconds
# on the interview VM); it is here for the day the connection is not good.
# To do without it, empty the PACKAGES list below.
#
# Needs the SDKs (dotnet-install-sdks). Running it again refreshes everything to
# the newest versions. Only a broken SDK makes it fail: a template or package
# that cannot be restored is reported and skipped.
set -e

export DOTNET_ROOT=/usr/share/dotnet DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
export PATH="$PATH:/usr/local/bin:$HOME/.dotnet/tools"

command -v dotnet >/dev/null || { echo "dotnet is not installed (the dotnet-install-sdks recipe does that)." >&2; exit 1; }

echo "Installing dotnet-ef..."
dotnet tool update --global dotnet-ef      # "update" installs it when it is not there yet

echo "Creating the HTTPS development certificate..."
dotnet dev-certs https || echo "note: could not create the development certificate." >&2
# Chrome keeps its own certificate store, which only exists after its first start.
if command -v certutil >/dev/null 2>&1 && [ ! -d "$HOME/.pki/nssdb" ]; then
    mkdir -p "$HOME/.pki/nssdb"
    certutil -d "sql:$HOME/.pki/nssdb" -N --empty-password || true
fi
dotnet dev-certs https --trust || echo "note: the certificate is not trusted system-wide; browsers will warn on https://localhost." >&2

# ---------------------------------------------------------------- warm the caches

WORK=$(mktemp -d)
trap 'dotnet build-server shutdown >/dev/null 2>&1 || true; rm -rf "$WORK"' EXIT

TEMPLATES=(console classlib webapi mvc worker xunit nunit mstest)

# name=version. "M" stands for the SDK's own major version (packages that are
# released together with .NET); "*" is the newest stable release. What a package
# depends on comes along by itself (EF Core, Npgsql, SqlClient, ...).
PACKAGES=(
    Microsoft.EntityFrameworkCore.SqlServer=M
    Microsoft.EntityFrameworkCore.Sqlite=M
    Microsoft.EntityFrameworkCore.InMemory=M
    Microsoft.EntityFrameworkCore.Design=M
    Npgsql.EntityFrameworkCore.PostgreSQL=M
    Microsoft.AspNetCore.Mvc.Testing=M
    Microsoft.AspNetCore.Authentication.JwtBearer=M
    Microsoft.AspNetCore.OpenApi=M
    "Swashbuckle.AspNetCore=*"
    "Serilog.AspNetCore=*"
    "Dapper=*"
    "FluentValidation=*"
    "MediatR=*"
    "AutoMapper=*"
    "Polly=*"
    "Newtonsoft.Json=*"
    "xunit=*"
    "xunit.runner.visualstudio=*"
    "NUnit=*"
    "NUnit3TestAdapter=*"
    "MSTest=*"
    "Microsoft.NET.Test.Sdk=*"
    "coverlet.collector=*"
    "Moq=*"
    "NSubstitute=*"
    "FluentAssertions=*"
    "Shouldly=*"
    "Bogus=*"
    "Testcontainers.MsSql=*"
    "Testcontainers.PostgreSql=*"
)

# write_project FILE TFM MAJOR name=version...
write_project() {
    local file=$1 tfm=$2 major=$3 entry name version
    shift 3
    {
        echo '<Project Sdk="Microsoft.NET.Sdk.Web">'
        echo "  <PropertyGroup><TargetFramework>$tfm</TargetFramework><NoWarn>NU1608;NU1701;NU1902;NU1903;NU1904</NoWarn></PropertyGroup>"
        echo '  <ItemGroup>'
        for entry in "$@"; do
            name=${entry%%=*} version=${entry#*=}
            [[ $version == M ]] && version="$major.*"
            echo "    <PackageReference Include=\"$name\" Version=\"$version\" />"
        done
        echo '  </ItemGroup>'
        echo '</Project>'
    } > "$file"
}

skipped=()
while read -r sdk; do
    major=${sdk%%.*}
    tfm="net$major.0"
    dir="$WORK/$tfm"
    mkdir -p "$dir"
    # Pin the folder to this SDK, as a task with a global.json would: each SDK then
    # uses its own templates and sets itself up (workload manifests, template cache).
    printf '{ "sdk": { "version": "%s", "rollForward": "latestFeature" } }\n' "$sdk" > "$dir/global.json"

    echo ""
    echo "== .NET $major (SDK $sdk): building its project templates"
    for template in "${TEMPLATES[@]}"; do
        # "Sample.xunit", not "xunit": a project named like a package it
        # references cannot be restored.
        if ( cd "$dir" && dotnet new "$template" -o "Sample.$template" >/dev/null 2>&1 && dotnet build "Sample.$template" -v quiet >/dev/null 2>&1 ); then
            continue
        fi
        if [[ $template == console ]]; then
            echo "The .NET $major SDK cannot build a console app: it is broken." >&2
            ( cd "$dir" && dotnet build "Sample.console" 2>&1 | tail -n 15 ) >&2 || true
            exit 1
        fi
        skipped+=("$tfm template $template")
    done

    (( ${#PACKAGES[@]} )) || continue
    echo "== .NET $major: downloading the usual packages"
    mkdir -p "$dir/packages"
    write_project "$dir/packages/packages.csproj" "$tfm" "$major" "${PACKAGES[@]}"
    if ! ( cd "$dir/packages" && dotnet restore -v quiet >/dev/null 2>&1 ); then
        # One package whose newest release does not fit this .NET version, or two
        # that disagree about a shared dependency, fail the whole lot: do them one
        # by one. Many libraries number their releases after .NET itself (Npgsql 8
        # for .NET 8), so where the newest does not fit, that one is tried.
        for entry in "${PACKAGES[@]}"; do
            name=${entry%%=*}
            write_project "$dir/packages/packages.csproj" "$tfm" "$major" "$entry"
            ( cd "$dir/packages" && dotnet restore -v quiet >/dev/null 2>&1 ) && continue
            write_project "$dir/packages/packages.csproj" "$tfm" "$major" "$name=M"
            ( cd "$dir/packages" && dotnet restore -v quiet >/dev/null 2>&1 ) || skipped+=("$tfm $name")
        done
    fi
done < <(dotnet --list-sdks | awk '{print $1}' | sort -V | awk -F. '{latest[$1]=$0} END {for (m in latest) print latest[m]}' | sort -V)

# The packages are unpacked in ~/.nuget/packages; the download cache next to
# them is a second copy of the same data.
dotnet nuget locals http-cache --clear >/dev/null 2>&1 || true
dotnet nuget locals temp --clear >/dev/null 2>&1 || true

echo ""
if (( ${#skipped[@]} )); then
    echo "Not available for that .NET version, skipped:"
    printf '    %s\n' "${skipped[@]}"
fi
echo "NuGet cache: $(du -sh "$HOME/.nuget/packages" 2>/dev/null | cut -f1) in ~/.nuget/packages"
echo "dotnet-ef: $(dotnet ef --version 2>&1 | tail -n1)"
echo ".NET interview tools complete!"
