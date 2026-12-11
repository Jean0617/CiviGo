// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'report_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(Report)
final reportProvider = ReportProvider._();

final class ReportProvider extends $NotifierProvider<Report, ReportState> {
  ReportProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reportProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reportHash();

  @$internal
  @override
  Report create() => Report();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReportState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReportState>(value),
    );
  }
}

String _$reportHash() => r'6f9aa66e56c5f2bfcbb9dcdd20cc4eba1a132a78';

abstract class _$Report extends $Notifier<ReportState> {
  ReportState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<ReportState, ReportState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ReportState, ReportState>,
              ReportState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
