import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class LineChartExample extends StatefulWidget {
  final List<FlSpot> spots;

  const LineChartExample({super.key, required this.spots});

  @override
  State<LineChartExample> createState() => _LineChartExampleState();
}

class _LineChartExampleState extends State<LineChartExample> {
  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    // print(widget.spots);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        width: MediaQuery.sizeOf(context).width,
        height: 150,
        child: LineChart(
          LineChartData(
            minY: -3,
            maxY: 3,
            minX: -5,
            maxX: 0,
            lineBarsData: [
              LineChartBarData(
                  spots: widget.spots,
                  barWidth: 1.5,
                  color: Colors.black,
                  dotData: FlDotData(show: false),
                  isCurved: true),
            ],
            titlesData: FlTitlesData(
              show: true,
              rightTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 15,
                  getTitlesWidget: (value, meta) => SizedBox(
                    width: 15,
                  ),
                ),
              ),
              topTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 20,
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    return Text("$value");
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 30,
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    return Text("$value");
                  },
                ),
              ),
            ),
            gridData: FlGridData(show: true, drawVerticalLine: false),
          ),
        ),
      ),
    );
  }
}
