import 'dart:ffi';
import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:logging/logging.dart';
import 'package:native_toolchain_xmake/native_toolchain_xmake.dart';
import 'package:native_toolchain_xmake/src/configure_options.dart';
import 'package:test/test.dart';

class CapturingXmake extends Xmake {
  CapturingXmake(CodeConfig config)
    : super(
        projectRoot: '.',
        codeConfig: config,
        logger: Logger.detached('test'),
      );

  List<String>? arguments;

  @override
  Future<void> call(List<String> args) async => arguments = args;
}

void main() {
  test('normalizes options and rejects toolchain-managed arguments', () {
    expect(configureArguments({'version': '1.17.3', 'gpu': true, 'jobs': 2}), [
      '--gpu=y',
      '--jobs=2',
      '--version=1.17.3',
    ]);
    expect(configureArguments({'gpu': false, 'n': 1, 'nice-name': 'x'}), [
      '--gpu=n',
      '--n=1',
      '--nice-name=x',
    ]);
    expect(configureArguments({'text': r'a b;$(not shell)'}), [
      r'--text=a b;$(not shell)',
    ]);
    for (final key in [
      'plat',
      'arch',
      'kind',
      'keep_symbols',
      'project',
      'a',
      'bad=name',
    ]) {
      expect(
        () => configureArguments({key: 'x'}),
        throwsArgumentError,
        reason: key,
      );
    }
    expect(() => configureArguments({'gpu': 2.5}), throwsArgumentError);
  });

  test(
    'config uses separate arguments and retains the default behavior',
    () async {
      final builder = BuildInputBuilder()
        ..setupShared(
          packageRoot: Directory.current.uri,
          packageName: 'sample',
          outputDirectoryShared: Directory.systemTemp.uri,
          outputFile: Directory.systemTemp.uri.resolve('output.json'),
        )
        ..setupBuildInput()
        ..config.setupBuild(linkingEnabled: false);
      builder.addExtension(
        CodeAssetExtension(
          targetArchitecture: Architecture.current,
          targetOS: OS.current,
          linkModePreference: LinkModePreference.dynamic,
        ),
      );
      final xmake = CapturingXmake(builder.build().config.code);
      await xmake.config(
        clean: true,
        configureOptions: {
          'gpu': true,
          'onnxruntime_version': '1.17.3',
          'text': r'quoted "value";$(not shell)',
        },
      );
      expect(
        xmake.arguments,
        containsAll([
          '--gpu=y',
          '--onnxruntime_version=1.17.3',
          r'--text=quoted "value";$(not shell)',
        ]),
      );
      await xmake.config();
      expect(xmake.arguments, isNot(contains('--gpu=y')));
      expect(xmake.arguments, containsAll(['--mode=release', '--kind=shared']));
    },
  );

  test(
    'library forwards the same options to build and link',
    () async {
      final dir = await Directory.systemTemp.createTemp(
        'native_xmake_options_',
      );
      addTearDown(() => dir.delete(recursive: true));
      await File.fromUri(dir.uri.resolve('xmake.lua')).writeAsString('''
option("gpu")
    set_showmenu(true)
    set_default(false)
option_end()
option("api_version")
    set_showmenu(true)
    set_default("1")
option_end()
option("keep_symbols")
    set_showmenu(true)
option_end()
target("sample")
    set_kind(get_config("kind"))
    add_files("sample.c")
    add_defines("GPU_VALUE=" .. (has_config("gpu") and "1" or "0"))
    add_defines("VERSION_VALUE=" .. (get_config("api_version") or "1"))
target_end()
''');
      await File.fromUri(dir.uri.resolve('sample.c')).writeAsString(
        'int configuration(void) { return 10 * VERSION_VALUE + GPU_VALUE; }\n',
      );
      final shared = await Directory.fromUri(dir.uri.resolve('hook_output/'))
          .create();
      final buildInput = BuildInputBuilder()
        ..setupShared(
          packageRoot: dir.uri,
          packageName: 'sample',
          outputDirectoryShared: shared.uri,
          outputFile: dir.uri.resolve('build.json'),
        )
        ..setupBuildInput()
        ..config.setupBuild(linkingEnabled: false);
      buildInput.addExtension(
        CodeAssetExtension(
          targetArchitecture: Architecture.current,
          targetOS: OS.current,
          linkModePreference: LinkModePreference.dynamic,
        ),
      );
      final library = XmakeLibrary(
        target: 'sample',
        assetName: 'sample.dart',
        linkHook: LinkHookMode.never,
        configureOptions: {'gpu': true, 'api_version': 4},
        logger: Logger.detached('test'),
      );
      int read(Uri file) => DynamicLibrary.open(file.toFilePath())
          .lookupFunction<Int32 Function(), int Function()>('configuration')();
      final buildOutput = BuildOutputBuilder();
      await library.build(input: buildInput.build(), output: buildOutput);
      final built = buildOutput.build().assets.code.single.file!;
      expect(read(built), 41);

      final linkInput = LinkInputBuilder()
        ..setupShared(
          packageRoot: dir.uri,
          packageName: 'sample',
          outputDirectoryShared: shared.uri,
          outputFile: dir.uri.resolve('link.json'),
        )
        ..setupLink(assets: [], assetsFromLinking: [], recordedUsesFile: null);
      linkInput.addExtension(
        CodeAssetExtension(
          targetArchitecture: Architecture.current,
          targetOS: OS.current,
          linkModePreference: LinkModePreference.dynamic,
        ),
      );
      final linkOutput = LinkOutputBuilder();
      await library.link(
        input: linkInput.build(),
        output: linkOutput,
        symbolsToKeep: ['configuration'],
      );
      expect(read(linkOutput.build().assets.code.single.file!), 41);
    },
    skip: !Platform.isLinux ? 'This fixture uses a Linux C compiler.' : false,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
