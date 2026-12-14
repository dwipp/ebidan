import 'package:bloc/bloc.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:ebidan/state_management/auth/cubit/user_cubit.dart';
import 'package:ebidan/state_management/general/cubit/connectivity_cubit.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';

part 'access_code_state.dart';

class AccessCodeCubit extends Cubit<AccessCodeState> {
  final UserCubit userCubit;
  AccessCodeCubit({required this.userCubit}) : super(AccessCodeInitial());

  final _functions = FirebaseFunctions.instanceFor(region: 'asia-southeast2');
  final _auth = FirebaseAuth.instance;

  /// Tebus kode akses lewat callable `redeemAccessCode`. Semua pengecekan
  /// (kedaluwarsa, kuota, pemakaian per-user) dan penulisan `premium_until`
  /// dilakukan server-side dalam satu transaksi.
  Future<void> redeemAccessCode(
    String code, {
    required ConnectivityState connectivity,
  }) async {
    if (connectivity.connected) {
      emit(AccessCodeLoading());
    } else {
      emit(AccessCodeFailure('Tidak ada koneksi internet'));
      return;
    }

    try {
      if (_auth.currentUser == null) {
        emit(const AccessCodeFailure('User belum login'));
        return;
      }

      final response = await _functions.httpsCallable('redeemAccessCode').call({
        'code': code,
      });

      final data = Map<String, dynamic>.from(response.data as Map);
      final premiumUntilMillis = data['premium_until'];

      if (premiumUntilMillis is num) {
        final newPremiumUntil =
            DateTime.fromMillisecondsSinceEpoch(premiumUntilMillis.toInt());
        final currentUser = userCubit.state;
        if (currentUser != null) {
          userCubit.loggedInUser(
            currentUser.copyWith(premiumUntil: newPremiumUntil),
          );
        }
      }

      emit(
        AccessCodeSuccess(
          title: (data['msg_title'] as String?) ?? '',
          desc: (data['msg_desc'] as String?) ?? '',
        ),
      );
    } on FirebaseFunctionsException catch (e) {
      emit(AccessCodeFailure(_errorMessage(e)));
    } catch (e) {
      emit(
        AccessCodeFailure(
          e is Exception
              ? e.toString().replaceAll('Exception: ', '')
              : 'Terjadi kesalahan',
        ),
      );
    }
  }

  void reset() => emit(AccessCodeInitial());

  static String _errorMessage(FirebaseFunctionsException e) {
    final message = e.message;
    if (message != null && message.isNotEmpty) return message;
    return 'Terjadi kesalahan';
  }
}
