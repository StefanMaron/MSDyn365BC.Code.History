# Installs BcContainerHelper.
#
# BcContainerHelper 6.1.21 and older extract artifacts with Expand-Archive on Linux.
# Under PowerShell 7.6.10, Expand-Archive does not turn backslashes in ZIP entry names
# into folders, so the Applications folder is missing and the build commits an empty tree.
# The fix (microsoft/navcontainerhelper PR 4240) is merged but not yet on PSGallery.
# Until a newer version is published, install the module from a pinned commit that has the fix.

$ErrorActionPreference = 'Stop'

$lastBrokenVersion = [version]'6.1.21'
$pinnedCommit = 'f6df7e9a1b4ac3a7733b7e654188fbeba0c24bf3'

$galleryVersion = [version](Find-Module BcContainerHelper).Version
if ($galleryVersion -gt $lastBrokenVersion) {
    Write-Host "Installing BcContainerHelper $galleryVersion from PSGallery"
    Install-Module BcContainerHelper -RequiredVersion $galleryVersion -Force
    return
}

Write-Host "BcContainerHelper $galleryVersion on PSGallery has the Linux extraction bug, installing from commit $pinnedCommit"
$tempFolder = Join-Path ([System.IO.Path]::GetTempPath()) "bcch-$pinnedCommit"
$zipFile = "$tempFolder.zip"
Invoke-WebRequest -Uri "https://github.com/microsoft/navcontainerhelper/archive/$pinnedCommit.zip" -OutFile $zipFile
Expand-Archive -Path $zipFile -DestinationPath $tempFolder -Force
$sourceFolder = Join-Path $tempFolder "navcontainerhelper-$pinnedCommit"

$moduleVersion = (Import-PowerShellDataFile (Join-Path $sourceFolder 'BcContainerHelper.psd1')).ModuleVersion
$userModulesFolder = ($env:PSModulePath -split [System.IO.Path]::PathSeparator)[0]
$targetFolder = Join-Path $userModulesFolder "BcContainerHelper/$moduleVersion"
New-Item -ItemType Directory -Path $targetFolder -Force | Out-Null
Copy-Item -Path (Join-Path $sourceFolder '*') -Destination $targetFolder -Recurse -Force

if (-not (Select-String -Path (Join-Path $targetFolder 'HelperFunctions.ps1') -Pattern 'function Expand-ZipArchiveOnLinux' -Quiet)) {
    throw "Installed BcContainerHelper does not contain the Linux ZIP extraction fix"
}
Write-Host "Installed BcContainerHelper $moduleVersion to $targetFolder"
