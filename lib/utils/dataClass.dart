import 'package:vector_math/vector_math_64.dart';

class PositionData {
  final double time;
  final int index;
  final double? x;
  final double? y;

  PositionData(this.time, this.index, this.x, this.y);
}

class OrientationData {
  final double time;
  final Vector3? orientation;

  OrientationData( this.orientation, {required this.time});
}

class ChartDataPoint {
  final double time;
  final double? value;

  ChartDataPoint(this.time, this.value);
}