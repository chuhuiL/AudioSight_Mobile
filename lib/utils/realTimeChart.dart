import 'dart:async';

import 'package:audiosight/utils/dataClass.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'dart:math';

class RealTimeLineChart extends StatefulWidget {
  final List<ChartDataPoint> data;
  final double minY;
  final double maxY;
  final Duration duration;
  final double Function() getCurrentTime;
  final void Function(ChartSeriesController)? onControllerReady;

  const RealTimeLineChart({
    super.key,
    required this.data,
    this.minY = 0,
    this.maxY = 5,
    this.duration = const Duration(seconds: 5),
    this.onControllerReady,
    required this.getCurrentTime,
  });

  @override
  State<RealTimeLineChart> createState() => _RealTimeLineChartState();
}

class _RealTimeLineChartState extends State<RealTimeLineChart> {
  ChartSeriesController? _seriesController;
  List<ChartDataPoint> visibleData = [];
  double? minY;
  double? maxY;
  double maxX = 0;
  late Timer timer;
  bool _isProcessing = false;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    getMinMax();
    timer = Timer.periodic(Duration(milliseconds: 30), (_) async {
      if (!_isProcessing) {
        _isProcessing = true;
        updateChartForVideoTime();
      }
    });
  }

  void updateChart() {
    final currentTime = widget.getCurrentTime();

    if (currentTime != maxX) {
      setState(() {
        maxX = currentTime / 1000;
      });
    }
    _isProcessing = false;
  }

  void updateChartForVideoTime() {
    final currTime = widget.getCurrentTime();
    double startTime = (currTime - 5000).clamp(0.0, currTime);
    int startIdx = lowerBound(widget.data, ChartDataPoint(startTime, null),
        compare: (a, b) => a.time.compareTo(b.time));
    // int endIdx = findEndIndex(fullData, currTime);
    int endIdx = lowerBound(widget.data, ChartDataPoint(currTime, null),
        compare: (a, b) => a.time.compareTo(b.time));

    List<ChartDataPoint> newVisible = widget.data.sublist(
      startIdx,
      endIdx.clamp(
          startIdx, widget.data.length), // in case same or out of bounds
    );

    // Determine changes
    final oldLength = visibleData.length;
    final newLength = newVisible.length;

    List<int> removedIndexes = List.generate(oldLength, (i) => i);
    List<int> addedIndexes = List.generate(newLength, (i) => i);

    // int unchangedPrefix = 0;
    // while (unchangedPrefix < oldLength &&
    //     unchangedPrefix < newLength &&
    //     visibleData[unchangedPrefix].time ==
    //         newVisible[unchangedPrefix].time) {
    //   unchangedPrefix++;
    // }

    setState(() {
      visibleData = newVisible;
    });
    _isProcessing = false;


    // // Efficient update
    // _seriesController!.updateDataSource(
    //   addedDataIndexes: addedIndexes,
    //   removedDataIndexes: removedIndexes,
    // );
  }

  void getMinMax() {
    final values = widget.data.map((d) => d.value).whereType<double>().toList();
    final min = values.isEmpty ? null : values.reduce((a, b) => a < b ? a : b);
    final max = values.isEmpty ? null : values.reduce((a, b) => a > b ? a : b);

    print('Min: $min, Max: $max');
    setState(() {
      minY = min;
      maxY = max;
    });
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
    timer.cancel();
  }

  @override
  Widget build(BuildContext context) {
    // final now = DateTime.now();
    if (minY == null || maxY == null) {
      getMinMax();
    }
    return SfCartesianChart(
      // tooltipBehavior: TooltipBehavior(
      //   enable: true,
      //   activationMode: ActivationMode.singleTap,
      // ),
      trackballBehavior: TrackballBehavior(
        enable: true,
        activationMode: ActivationMode.singleTap,
        tooltipSettings: InteractiveTooltip(enable: true),
      ),
      plotAreaBorderWidth: 1,
      primaryXAxis: NumericAxis(
        // minimum: maxX - 5,
        // maximum: maxX,
        interval: 1,
        numberFormat: NumberFormat('###'),
        title: AxisTitle(text: 'Time (s)'),
      ),
      primaryYAxis: NumericAxis(
        minimum: minY != null ? ((minY! + 5) ~/ 10) * 10 : null,
        maximum: maxY != null ? ((maxY! - 5) ~/ 10) * 10 : null,
        title: AxisTitle(text: 'Value (x)'),
      ),
      series: <LineSeries<ChartDataPoint, double>>[
        LineSeries<ChartDataPoint, double>(
          onRendererCreated: (ChartSeriesController controller) {
            _seriesController = controller;
            if (widget.onControllerReady != null) {
              widget.onControllerReady!(controller);
            }
          },
          dataSource: visibleData,
          xValueMapper: (d, _) => d.time / 1000, // x = -duration to 0
          yValueMapper: (d, _) => d.value,
          animationDuration: 0,
          color: Colors.blue,
          width: 2,
        ),
      ],
    );
  }
}
