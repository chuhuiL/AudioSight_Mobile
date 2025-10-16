import 'dart:math';

import 'package:vector_math/vector_math_64.dart';

class KalmanFilter3D {
  late Matrix3 P; // Covariance matrix
  late Matrix3 Q; // Process noise covariance
  late Matrix3 R; // Measurement noise covariance
  late Vector3 state; // [Roll, Pitch, Yaw]

  KalmanFilter3D() {
    // Initialize state as (0,0,0) - No initial rotation
    state = Vector3.zero();

    // Initial covariance matrix (uncertainty)
    P = Matrix3.identity()..scale(0.1);

    // Process noise (small)
    Q = Matrix3.identity()..scale(0.01);

    // Measurement noise (higher uncertainty)
    R = Matrix3.identity()..scale(0.1);
  }

  // Predict step using gyroscope (angular velocities in rad/s)
  void predict(Vector3 gyro, double dt) {
    // Predict new orientation using gyroscope (Euler integration)
    Vector3 deltaAngle = gyro * dt;
    state += deltaAngle;

    // Increase uncertainty in prediction
    P = P + Q;
  }

  // Update step using accelerometer & magnetometer
  void update(Vector3 accel, Vector3 mag) {
    // Convert accelerometer to roll & pitch
    double roll = atan2(accel.y, accel.z);
    double pitch = atan2(-accel.x, sqrt(accel.y * accel.y + accel.z * accel.z));

    // Convert magnetometer to yaw
    double yaw = atan2(mag.y, mag.x);

    // Measurement vector
    Vector3 measurement = Vector3(roll, pitch, yaw);

    // Kalman Gain (K = P / (P + R))
    Matrix3 S = P + R;
    if (S.invert() != 0) {
      Matrix3 K = P.multiplied(S);
      // Update state estimate
      state += K.transform(measurement - state);

      // Update error covariance
      P = (Matrix3.identity() - K) * P;
    }
  }

  Vector3 getOrientation() {
    return state * (180 / pi); // Convert to degrees 
  }
}
