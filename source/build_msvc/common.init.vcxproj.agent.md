# common.init.vcxproj Agent Notes

## Purpose

Defines shared MSVC toolset, output/intermediate folders, warning policy, and common linker libraries for Windows projects.

## Nu Risk

- Defaults to Visual Studio toolset `v143`; an explicit `PlatformToolset` property overrides it.
- When `vcpkg_installed` exists beside the solution (vcpkg manifest mode), its include and library folders are searched.
- Include paths cover `src/libmw` and `src/secp256k1-zkp`; there is no plain `src/secp256k1` tree.
- Shared `OutDir` and `IntDir` affect every project in the solution.
- Common Windows system libraries are inherited by backend, wallet, and Qt targets.

## Do Not Break

- Do not change the platform toolset, output layout, or inherited linker dependencies without verifying all Windows targets.
- Keep Release and Debug property groups aligned unless a difference is intentional and documented.

## Verification

- `git diff --check`
- Run or request a Windows build after functional XML changes.
