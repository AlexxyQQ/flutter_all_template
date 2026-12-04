import 'package:injectable/injectable.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
// brick:if use_notifications
import '../../../../core/services/notification/domain/notification_permission_api.dart';
// brick:end
import '../../domain/enums/app_permission.dart';
import '../../domain/enums/app_permission_status.dart';
import '../../domain/repositories/permission_repository.dart';
import '../data_sources/permission_platform_data_source.dart';

@LazySingleton(as: IPermissionRepository)
class PermissionRepositoryImpl implements IPermissionRepository {
  PermissionRepositoryImpl({
    // brick:if use_notifications
    required INotificationPermissionApi notifications,
    // brick:end
    required IPermissionPlatformDataSource platform,
  }) : // brick:if use_notifications
       _notifications = notifications,
       // brick:end
       _platform = platform;

  final IPermissionPlatformDataSource _platform;

  // brick:if use_notifications
  final INotificationPermissionApi _notifications;
  // brick:end

  @override
  ResultFuture<AppPermissionStatus> check({
    required AppPermission permission,
  }) => guard(() async {
    // brick:if use_notifications
    if (permission == AppPermission.notification &&
        await _notifications.isPermissionGranted()) {
      return AppPermissionStatus.granted;
    }
    // brick:end
    return _platform.status(permission: permission);
  });

  @override
  ResultFuture<AppPermissionStatus> request({
    required AppPermission permission,
  }) => guard(() async {
    // brick:if use_notifications
    if (permission == AppPermission.notification) {
      if (await _notifications.requestPermission()) {
        return AppPermissionStatus.granted;
      }
      return _platform.status(permission: permission);
    }
    // brick:end
    return _platform.request(permission: permission);
  });

  @override
  ResultFuture<bool> openSettings() => guard(_platform.openAppSettings);

  @override
  ResultFuture<bool> isLocationServiceEnabled() =>
      guard(_platform.isLocationServiceEnabled);

  @override
  ResultFuture<bool> openLocationSettings() =>
      guard(_platform.openLocationSettings);
}
