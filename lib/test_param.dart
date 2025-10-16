import 'package:path/path.dart' as Path;

class TestParam {
  final int count;
  double? start;
  double? end;

  TestParam({required this.count, required this.start, required this.end});

  Map<String, dynamic> toJson() {
    return {'count': count};
  }
}

class AversionTest extends TestParam {
  final List<String> selectedPaths;
  double vol;
  Map<String, Map<String, List<dynamic>>> timeMark = {};

  AversionTest({
    required this.selectedPaths,
    required this.vol,
    required super.count,
  }) : super(start: null, end: null);

  List<String> getSoundList() =>
      selectedPaths.map((e) => Path.basenameWithoutExtension(e)).toList();

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': 'AversionTest',
      'count': count,
      'vol': vol,
      'sounds': getSoundList(),
      'start': start,
      'end': end,
      'timeMark': timeMark
    };
  }
}

class PLRTest extends TestParam {
  final double duration;
  Map<String, Map<String, List<dynamic>>> timeMark = {};

  PLRTest({required this.duration, required super.count})
      : super(start: null, end: null);

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': 'PLRTest',
      'count': count,
      'duration': duration,
      'start': start,
      'end': end,
      'timeMark': timeMark
    };
  }
}

class LoudnessTest extends TestParam {
  double vol;
  final Map<String, Map<String, List<String>>> result = {};
  Map<String, Map<String, List<dynamic>>> timeMark = {};

  LoudnessTest({required this.vol, required super.count})
      : super(start: null, end: null);

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': 'LoudnessTest',
      'count': count,
      'vol': vol,
      'results': result,
      'start': start,
      'end': end,
      'timeMark': timeMark
    };
  }
}

class LETest extends TestParam {
  double vol;
  final result = {};
  Map<String, Map<String, List<dynamic>>> timeMark = {};

  LETest({required this.vol, required super.count}) : super( start: null, end: null);

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': 'LETest',
      'count': count,
      'vol': vol,
      'results': result,
      'start': start,
      'end': end,
      'timeMark': timeMark
    };
  }
}
