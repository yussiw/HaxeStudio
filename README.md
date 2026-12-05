# Haxe Studio

A native Haxe IDE concept for **Windows and Android**.

Haxe Studio is intended to let developers create, edit, test, and export Haxe projects from one workspace. The IDE itself is being built with Haxe, Lime, and OpenFL so the same application code can target desktop and mobile.

## Current status

**0.1.0 — Workspace prototype**

- [x] Cross-platform Haxe/OpenFL project foundation
- [x] Responsive workspace layout
- [x] Editable Haxe source area
- [ ] Real file explorer and project opening
- [ ] Syntax highlighting and code completion
- [ ] Save and load project files
- [ ] Haxe compiler integration
- [ ] Windows executable export
- [ ] Android APK export
- [ ] ZIP project export
- [ ] GitHub Actions build integration

The current editor area is a prototype. It does not yet save files, compile code, or provide language intelligence.

## Requirements

- Haxe 4.3.7 or newer
- Lime 8.3.2
- OpenFL 9.5.2
- hxcpp (necessário para compilar o executável nativo no Windows)

Install the libraries:

```sh
haxelib install lime 8.3.2
haxelib install openfl 9.5.2
haxelib install hxcpp
haxelib run lime setup
```

## Downloads (Windows)

Cada release traz dois ZIPs:

- **`...-Windows-Online.zip`**: leve. Só o app; o Haxe e as bibliotecas escolhidas são baixados da internet na primeira execução.
- **`...-Windows-Offline.zip`**: completo (cerca de 200 MB). Inclui o Haxe e as bibliotecas na pasta `payload/`, então a instalação não precisa de internet.

O app detecta sozinho: se a pasta `payload/` existir ao lado do `.exe`, instala offline; se não, baixa online.

## Run

```sh
lime test windows
```

For Android, configure the Android SDK, NDK, and Java first, then run:

```sh
lime build android
```

Android toolchain setup is documented by Lime: https://lime.openfl.org/docs/advanced-setup/android/

## Direction

The planned architecture has three major areas:

1. **Workspace:** editor, project tree, tabs, and panels.
2. **Haxe toolchain:** compiler, Haxelib, diagnostics, and build targets.
3. **Export pipeline:** native builds, ZIP packaging, and remote GitHub Actions builds.

The project will prioritize real Haxe source files and the official Haxe compiler. Script interpreters are not intended to replace the language toolchain.
