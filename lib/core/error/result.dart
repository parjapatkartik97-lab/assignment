import 'package:ocr_scanner_app/core/error/failures.dart';

sealed class AppResult<T> {
  const AppResult();

  R fold<R>({required R Function(T data) onSuccess, required R Function(Failure f) onFailure});
}

final class Success<T> extends AppResult<T> {
  const Success(this.data);
  final T data;

  @override
  R fold<R>({required R Function(T data) onSuccess, required R Function(Failure f) onFailure}) {
    return onSuccess(data);
  }
}

final class FailureResult<T> extends AppResult<T> {
  const FailureResult(this.failure);
  final Failure failure;

  @override
  R fold<R>({required R Function(T data) onSuccess, required R Function(Failure f) onFailure}) {
    return onFailure(failure);
  }
}
