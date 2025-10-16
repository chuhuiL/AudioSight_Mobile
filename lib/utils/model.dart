import 'dart:async';

import 'package:audiosight/utils/dataClass.dart';
import 'package:audiosight/utils/kalmanFilter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cube/flutter_cube.dart';

class HModel extends StatefulWidget {
  final KalmanFilter3D? kalmanFilter;
  final Vector3 Function()? getOrientation;
  final List<OrientationData>? orientations;
  final double Function()? getCurrentTime;

  const HModel(
      {super.key, this.kalmanFilter, this.getOrientation, this.orientations, this.getCurrentTime});

  @override
  State<HModel> createState() => _HModelState();
}

class _HModelState extends State<HModel> {
  late Object head;
  Timer? _updateTimer;
  bool _isProcessing = false;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    head = Object(
        // fileName: "assets/models/Homerhead3D.obj",
        fileName: "assets/models/head.obj",
        isAsset: true,
        //Initial position
        rotation: Vector3(0, 180, 0),
        scale: Vector3(8, 8, 8));

    _updateTimer = Timer.periodic(Duration(milliseconds: 20), (timer) async {
      if (_isProcessing){
        return;
      }
      _isProcessing = true;
      updateModel();
    });
  }

  void updateModel() async {
    setState(() {
      var rotation = null;
      if (widget.orientations == null && widget.kalmanFilter != null){
        rotation = widget.kalmanFilter!.getOrientation();
      } else {
        rotation = widget.getOrientation!();
        // print(rotation);
      }
      // print(rotation);
      if (rotation != null &&
          rotation.x != 0 &&
          rotation.y != 0 &&
          rotation.z != 0) {
        // head.rotation.setValues(rotation.x, rotation.y + 180, 0);
        head.rotation.setValues(rotation.x, rotation.y, rotation.z - 90);
        head.updateTransform();
      }
    });
    _isProcessing = false;
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
    _updateTimer!.cancel();
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Cube(
          interactive: true,
          onSceneCreated: (Scene scene) => scene.world.add(head)),
    );
  }
}
