# xmake

[English](README.md) | [中文](README_zh.md)

## Why xmake instead of CMake?

- I think it had something to do with how `compile_commands.json` is generated.
- I like commands such as `dart run hello_world`. With xmake, I can use `xmake run hello_world` in much the same way.

## Prerequisites

### 1. Install xmake

```bash
dart run native_toolchain_xmake:install
```

This command runs the following platform-specific installers:

- Windows

  ```powershell
  irm https://xmake.io/psget.text | iex
  ```

- Linux

  ```bash
  curl -fsSL https://xmake.io/shget.text | bash
  ```

  Or:

  ```bash
  wget https://xmake.io/shget.text -O - | bash
  ```

- macOS

  ```bash
  brew install xmake
  ```

  > [!NOTE]
  > The official Bash installer can result in library lookup errors on macOS.

### 2. Install Zig for cross-compilation

This package uses Zig by default for cross-compilation. See the [Zig installation guide](https://ziglang.org/learn/getting-started/#managers).

- Windows

  ```powershell
  winget install -e --id zig.zig
  ```

- macOS

  ```bash
  brew install zig
  ```

## Agent skill

The bundled [dart-xmake skill](skills/dart-xmake/SKILL.md) covers native project
setup, Dart build hooks, and native tree shaking.

```bash
dart run skills@ get -p native_toolchain_xmake
```

## Examples

```dart
// build.dart
void main(List<String> args) async {
  await build(args, (input, output) async {
    if (input.config.buildCodeAssets) {
      // Flutter requires this check.
      await XmakeLibrary(
        target: 'project_xmake',
        libHintName: 'project_xmake',
        assetName: 'src/native/project_xmake.g.dart',
      ).build(input: input, output: output);
    }
  });
}
```

```dart
// link.dart
void main(List<String> args) async {
  await link(args, (input, output) async {
    await XmakeLibrary(
      target: 'project_xmake',
      libHintName: 'project_xmake',
      assetName: 'src/native/project_xmake.g.dart',
    ).link(
      input: input,
      output: output,
      symbolsToKeep: input.recordedUses?.calls.keys.cast<Method>().map(
        (e) => recordUseMapping[e.name]!,
      ) ?? recordUseMapping.values,
    );
  });
}
```


## Custom xmake options

Pass project options to both build and link using `configureOptions`:

```dart
final library = XmakeLibrary(
  target: 'onnxruntime',
  assetName: 'src/native/onnxruntime.g.dart',
  linkHook: LinkHookMode.never,
  configureOptions: {
    'gpu': true,
    'onnxruntime_version': '1.17.3',
  },
);
```

Values can be strings, booleans, or integers; booleans become `y` or `n`.
Each option is passed as a separate argument. Toolchain-controlled options,
including `plat`, `arch`, `kind`, and `keep_symbols`, cannot be overridden.

Changing options keeps the existing install directories. If stale files remain,
clear the install directory and the project's hook cache, then rebuild.

## xmake

- [xmake and Dart hooks](../../example/project_xmake/)
- [Embed resource files](../../example/embed/)

## Development

For coding agents:

- Keep the English and Chinese READMEs in sync.

### Rule development in this repository

The `project_xmake` and `embed` examples and their test fixtures use
`configs = {local_source = true}` to read rules from the current checkout.
Keep this setting in both the example project and its native package's source
project. This is repository development configuration; users only need the
published `dart_native` version. `template_adapter` keeps the default remote
source to test the published version-to-commit mapping.

## Issues

- [x] [Hooks lose environment variables](https://github.com/dart-lang/native/issues/3304)
- [x] [Cross-compilation issue](https://github.com/dart-lang/sdk/issues/63953)
- [x] [Tree shaking fails on Windows](https://github.com/dart-lang/native/pull/3773)
- [x] Cross-compiling with tree shaking still needs validation, including Zig toolchain compatibility.

### Known issue

If the network connection drops while xmake is downloading a tool during debugging, a child process such as `curl` may keep running and hold files open.

Use the following command to investigate, then stop the affected processes:

```bash
xmake -vD
```
