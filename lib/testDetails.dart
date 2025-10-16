import 'dart:async';
import 'dart:io';

import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:amplify_storage_s3/amplify_storage_s3.dart';
import 'package:audiosight/utils/dataClass.dart';
import 'package:audiosight/utils/lineChart.dart';
import 'package:audiosight/utils/model.dart';
import 'package:audiosight/utils/realtimeChart.dart';
import 'package:audiosight/widgets/s3VideoPlayer.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:vector_math/vector_math_64.dart' hide Colors;
import 'package:video_player/video_player.dart';
import 'package:csv/csv.dart';
import 'package:path/path.dart' as p;

class TestDetails extends StatefulWidget {
  const TestDetails({super.key, required this.filePath});
  final String filePath;

  @override
  State<TestDetails> createState() => _TestDetailsState();
}

class _TestDetailsState extends State<TestDetails> {
  // KalmanFilter3D _kalmanFilter = KalmanFilter3D();
  late VideoPlayerController _controller;
  bool _isInitialized = false;
  late Uri _videoUri;
  late List<PositionData> _positionDataList;
  Timer? _timer;
  List<OrientationData> _orientationDataList = [];
  int dataFrameIndex = 0;
  List<ChartDataPoint> data = [];
  ChartSeriesController? chartController;
  double currentTime = 0.0;
  Vector3 currOrientation = Vector3(0, 0, 0);

  Future<void> getDownloadUrl() async {
    try {
      //Get video URL
      print(p.join(widget.filePath, "annotated.mp4").replaceAll(" ", "%20"));
      final vResult = await Amplify.Storage.getUrl(
              path: StoragePath.fromString(p
                  .join(widget.filePath, "annotated.mp4")
                  .replaceAll(" ", "%20")))
          .result;
      print(vResult.url);

      //Download motion CSV

      final cResult = await Amplify.Storage.getUrl(
              path: StoragePath.fromString(p
                  .join(widget.filePath, "combined.csv")
                  .replaceAll(" ", "%20")))
          .result;
      final response = await http.get(cResult.url);
      final dir =
          await getApplicationDocumentsDirectory(); // from path_provider
      final file = File('${dir.path}/combined.csv');
      await file.writeAsBytes(response.bodyBytes);

      final contents = await file.readAsString();

      //Parse CSV
      List rows = const CsvToListConverter(fieldDelimiter: ",", eol: "\n")
          .convert(contents);

      rows.removeAt(0);
      final positionData = rows.map(
        (row) {
          return PositionData(
              double.parse(row[4].toString()),
              int.parse(row[1].toString()),
              row[3] == 0 ? double.tryParse(row[9].toString()) : null,
              row[3] == 0 ? double.tryParse(row[10].toString()) : null);
        },
      ).toList();

      //Download orientation CSV

      final oResult = await Amplify.Storage.getUrl(
              path: StoragePath.fromString(p
                  .join(widget.filePath, "orientation_estimates.csv")
                  .replaceAll(" ", "%20")))
          .result;

      final response1 = await http.get(oResult.url);
      final dir1 =
          await getApplicationDocumentsDirectory(); // from path_provider
      final file1 = File('${dir1.path}/orientation.csv');
      await file1.writeAsBytes(response1.bodyBytes);

      final content1 = await file1.readAsString();
      //Parse CSV
      List rows1 = const CsvToListConverter(fieldDelimiter: ",", eol: "\n")
          .convert(content1);

      rows1.removeAt(0);
      final orientationData = rows1.map(
        (row) {
          // print(row);
          return OrientationData(
            Vector3(
                double.parse(row[2].toString()),
                double.parse(row[3].toString()),
                double.parse(row[4].toString())),
            time: double.parse(row[1].toString()),
          );
        },
      ).toList();

      // print("Orientation data lenght: ${orientationData.length}");
      if (mounted) {
        setState(() {
          _positionDataList = positionData;
          _orientationDataList = orientationData;
          data = _positionDataList.map((d) {
            return ChartDataPoint(d.time, d.x);
          }).toList();
          _videoUri = vResult.url;
          _controller = VideoPlayerController.networkUrl(_videoUri);
          _isInitialized = true;
        });
      }

      // ,frame_index,blink_prob,blink_pred,frame_time,sclera_x,sclera_y,iris_x,iris_y,pupil_x,pupil_y

      debugPrint('url: ${vResult.url}');
    } on StorageException catch (e) {
      safePrint(e.message);
    }
  }

  void onVideoControllerInitailization() {
    setState(() {
      _isInitialized = true;
    });
  }

  // void _updateDataPoint(lastUpdate, currentTime) {
  //   print("currentTime: $currentTime, dataFrameIndex: $dataFrameIndex");
  //   while (_positionDataList[dataFrameIndex + 1].time <= currentTime) {
  //     // Efficient update
  //     print(
  //         "adding datapoint: ${_positionDataList[dataFrameIndex + 1].time}, ${_positionDataList[dataFrameIndex + 1].index}, ${_positionDataList[dataFrameIndex + 1].x}");

  //     data.add(ChartDataPoint(
  //         currentTime - _positionDataList[dataFrameIndex + 1].time,
  //         _positionDataList[dataFrameIndex + 1].x));
  //     print("added, length: ${data.length}");
  //     dataFrameIndex += 1;
  //     // if (chartController != null && mounted) {
  //     //   chartController!.updateDataSource(
  //     //     addedDataIndexes: <int>[499],
  //     //     removedDataIndexes: <int>[0],
  //     //   );
  //     // }

  //     // data.removeAt(0);
  //     // print("removed at 0, length: ${data.length}");
  //     setState(() {});
  //   }

  // }

  Vector3 findClosestOrientation() {
    int index = lowerBound<OrientationData>(
      _orientationDataList,
      OrientationData(
          time: _controller.value.position.inMilliseconds.toDouble(), null),
      compare: (dp, target) => dp.time.compareTo(target.time),
    );
    return _orientationDataList[index].orientation!;
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    getDownloadUrl();
    _timer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Details",
          style:
              TextStyle(color: Color(0xff2B85FF), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.grey[300],
        elevation: 1,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.all(8),
              child: Row(
                children: [
                  Text(
                    "Eye Movement Recording",
                    style: TextStyle(fontSize: 18),
                  )
                ],
              ),
            ),
            SizedBox(
              height: 12,
            ),
            _isInitialized
                ? Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Card(
                      elevation: 3,
                      child: S3VideoPlayer(
                        controller: _controller,
                        initializationCallback: onVideoControllerInitailization,
                      ),
                    ))
                : SizedBox(
                    height: 10,
                  ),
            _isInitialized
                ? SizedBox(
                    height: 300,
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Card(
                        elevation: 3,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              HModel(
                                getOrientation: () => findClosestOrientation(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ))
                : Center(
                    child: CircularProgressIndicator(),
                  ),
            // SizedBox(
            //   height: 300,
            //   child: Padding(
            //     padding: EdgeInsets.all(8),
            //     child: Card(
            //       elevation: 3,
            //       child: LineChartExample(spots: []),
            //     ),
            //   ),
            // ),
            _isInitialized
                ? RealTimeLineChart(
                    data: data,
                    duration: const Duration(seconds: 5),
                    onControllerReady: (c) => chartController = c,
                    getCurrentTime: () =>
                        _controller.value.position.inMilliseconds.toDouble(),
                  )
                : SizedBox(),
          ],
        ),
      ),
    );
  }
}
