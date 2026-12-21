.DEFAULT_GOAL := package
.PHONY: package

POWERSHELL ?= pwsh

# Build a CurseForge upload ZIP using the version in the addon manifest.
package:
	$(POWERSHELL) -NoLogo -NoProfile -File scripts/package.ps1
