import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

final class CameraFailure extends Failure {
  const CameraFailure(super.message);
}

final class OcrFailure extends Failure {
  const OcrFailure(super.message);
}

final class PermissionFailure extends Failure {
  const PermissionFailure(super.message);
}

final class UnknownFailure extends Failure {
  const UnknownFailure(super.message);
}
