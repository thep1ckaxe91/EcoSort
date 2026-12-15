import 'package:ecosort/features/camera/camera_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Camera đen sau khi kéo thanh thông báo / chuyển app rồi quay lại.
void main() {
  CameraLifecycleAction act(AppLifecycleState s,
          {bool active = false, bool paused = false}) =>
      cameraLifecycleAction(s,
          hasActiveCamera: active, pausedByLifecycle: paused);

  test('leaving the app while the camera runs releases it', () {
    expect(act(AppLifecycleState.inactive, active: true),
        CameraLifecycleAction.release);
    expect(act(AppLifecycleState.paused, active: true),
        CameraLifecycleAction.release);
    expect(act(AppLifecycleState.hidden, active: true),
        CameraLifecycleAction.release);
  });

  test('coming back after the app released the camera re-opens it', () {
    // Đúng chuỗi khi kéo thanh thông báo: inactive (tắt) -> resumed (mở lại)
    var paused = false;
    var active = true;
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      switch (act(s, active: active, paused: paused)) {
        case CameraLifecycleAction.release:
          paused = true;
          active = false;
        case CameraLifecycleAction.resume:
          paused = false;
          active = true;
        case CameraLifecycleAction.none:
          break;
      }
    }
    expect(active, isTrue);
    expect(paused, isFalse);
  });

  test('a second inactive/paused while released does nothing', () {
    expect(act(AppLifecycleState.paused, active: false, paused: true),
        CameraLifecycleAction.none);
  });

  test('no re-open loop after the permission dialog was denied', () {
    // Hộp thoại xin quyền cũng gây inactive -> resumed, nhưng app không tự tắt
    // camera (chưa có camera), nên không được mở lại để hỏi quyền lần nữa.
    expect(act(AppLifecycleState.inactive), CameraLifecycleAction.none);
    expect(act(AppLifecycleState.resumed), CameraLifecycleAction.none);
  });

  test('resumed with a running camera does not re-open it', () {
    expect(act(AppLifecycleState.resumed, active: true),
        CameraLifecycleAction.none);
  });
}
