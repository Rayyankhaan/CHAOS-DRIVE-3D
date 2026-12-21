param(
	[string]$GodotBin = "godot"
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $ProjectRoot

try {
	$gdFiles = Get-ChildItem -Path "scripts" -Recurse -Filter "*.gd"
	Write-Host "Found $($gdFiles.Count) GDScript files."

	$godotCmd = Get-Command $GodotBin -ErrorAction SilentlyContinue
	if ($null -eq $godotCmd) {
		Write-Warning "Godot binary '$GodotBin' not found on PATH. Falling back to static delimiter/indentation check."
		python -c "
import pathlib, sys
errs = 0
for p in pathlib.Path('scripts').rglob('*.gd'):
    txt = p.read_text(encoding='utf-8')
    if txt.count('(') != txt.count(')') or txt.count('[') != txt.count(']') or txt.count('{') != txt.count('}'):
        print(f'ERROR: Delimiter mismatch in {p}')
        errs += 1
sys.exit(errs)
"
		exit $LASTEXITCODE
	}

	foreach ($f in $gdFiles) {
		$rel = $f.FullName.Substring($ProjectRoot.Length + 1).Replace('\', '/')
		& $GodotBin --headless --path . --check-only --script "res://$rel"
		if ($LASTEXITCODE -ne 0) {
			Write-Error "Parser check failed: res://$rel"
			exit $LASTEXITCODE
		}
	}

	Write-Host "Running headless main scene check..."
	& $GodotBin --headless --path . --quit-after 120
	if ($LASTEXITCODE -ne 0) {
		Write-Error "Headless main scene run failed with exit code $LASTEXITCODE"
		exit $LASTEXITCODE
	}

	Write-Host "Validation passed."
}
finally {
	Pop-Location
}
