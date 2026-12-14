import 'package:bloc/bloc.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:ebidan/state_management/general/cubit/connectivity_cubit.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';

part 'check_access_code_state.dart';

class CheckAccessCodeCubit extends Cubit<CheckAccessCodeState> {
  CheckAccessCodeCubit() : super(CheckAccessCodeInitial());

  final _functions = FirebaseFunctions.instanceFor(region: 'asia-southeast2');
  final _auth = FirebaseAuth.instance;

  /// Validasi kode akses lewat callable `redeemAccessCode` (validateOnly),
  /// tanpa menulis apa pun di Firestore.
  Future<void> checkAccessCode(
    String code, {
    required ConnectivityState connectivity,
  }) async {
    if (connectivity.connected) {
      emit(CheckAccessCodeLoading());
    } else {
      emit(CheckAccessCodeFailure('Tidak ada koneksi internet'));
      return;
    }

    try {
      if (_auth.currentUser == null) {
        emit(const CheckAccessCodeFailure('User belum login'));
        return;
      }

      await _functions.httpsCallable('redeemAccessCode').call({
        'code': code,
        'validateOnly': true,
      });

      emit(CheckAccessCodeSuccess());
    } on FirebaseFunctionsException catch (e) {
      emit(CheckAccessCodeFailure(_errorMessage(e)));
    } catch (e) {
      emit(
        CheckAccessCodeFailure(
          e is Exception
              ? e.toString().replaceAll('Exception: ', '')
              : 'Terjadi kesalahan',
        ),
      );
    }
  }

  static String _errorMessage(FirebaseFunctionsException e) {
    final message = e.message;
    if (message != null && message.isNotEmpty) return message;
    return 'Terjadi kesalahan';
  }
}
