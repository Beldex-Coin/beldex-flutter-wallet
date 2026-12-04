import 'dart:async';
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:beldex_coin/src/exceptions/setup_wallet_exception.dart';
import 'package:beldex_coin/src/native/wallet.dart' as beldex_wallet;
import 'package:beldex_coin/src/util/convert_utf8_to_string.dart';

int _boolToInt(bool value) => value ? 1 : 0;

final statusSyncChannel =
    BasicMessageChannel<ByteData>('beldex_coin.sync_listener', BinaryCodec());

final beldexMethodChannel = MethodChannel('beldex_coin');

int getSyncingHeight() => beldex_wallet.getSyncingHeightNative();

bool isNeededToRefresh() => beldex_wallet.isNeededToRefreshNative() != 0;

bool isNewTransactionExist() => beldex_wallet.isNewTransactionExistNative() != 0;

bool _isNewTransactionExistSync(int _) =>
    beldex_wallet.isNewTransactionExistNative() != 0;

/// Runs the blocking native read on a background isolate.
Future<bool> isNewTransactionExistAsync() =>
    compute<int, bool>(_isNewTransactionExistSync, 0);

String getFilename() =>
    convertUTF8ToString(pointer: beldex_wallet.getFileNameNative());

String _getSeedSync(int _) => convertUTF8ToString(pointer: beldex_wallet.getSeedNative());

/// Runs the blocking native seed read on a background isolate. The native
/// read acquires the wallet's mutex and can block while the wallet is busy
/// (e.g. refreshing), which would freeze the UI thread if called during
/// widget build and cause an ANR.
Future<String> getSeedAsync() => compute<int, String>(_getSeedSync, 0);

String getAddress({int accountIndex = 0, int addressIndex = 0}) =>
    convertUTF8ToString(
        pointer: beldex_wallet.getAddressNative(accountIndex, addressIndex));

int _getFullBalanceSync(int accountIndex) =>
    beldex_wallet.getFullBalanceNative(accountIndex);

Future<int> getFullBalance({int accountIndex = 0}) =>
  compute<int, int>(_getFullBalanceSync, accountIndex);

int _getUnlockedBalanceSync(int accountIndex) =>
    beldex_wallet.getUnlockedBalanceNative(accountIndex);

Future<int> getUnlockedBalance({int accountIndex = 0}) =>
    compute<int, int>(_getUnlockedBalanceSync, accountIndex);

int getCurrentHeight() => beldex_wallet.getCurrentHeightNative();

int _getCurrentHeightSync(int _) => beldex_wallet.getCurrentHeightNative();

/// Runs the blocking native height query on a background isolate so the
/// wallet-mutex wait cannot stall the UI thread.
Future<int> getCurrentHeightAsync() =>
    compute<int, int>(_getCurrentHeightSync, 0);

int getNodeHeightSync() => beldex_wallet.getNodeHeightNative();

bool isRefreshingSync() => beldex_wallet.isRefreshingNative() != 0;

bool isConnectedSync() => beldex_wallet.isConnectedNative() != 0;

bool setupNodeSync(
    {required String address,
    String? login,
    String? password,
    bool useSSL = false,
    bool isLightWallet = false}) {
  final addressPointer = address.toNativeUtf8();
  final Pointer<Utf8> loginPointer = (login ?? '').toNativeUtf8();
  final Pointer<Utf8> passwordPointer = (password ?? '').toNativeUtf8();

  final isSetupNode = beldex_wallet.setupNodeNative(
          addressPointer,
          loginPointer,
          passwordPointer,
          _boolToInt(useSSL),
          _boolToInt(isLightWallet));

  calloc.free(addressPointer);
  calloc.free(loginPointer);
  calloc.free(passwordPointer);

  if (!isSetupNode.good) {
    throw SetupWalletException(
        message: isSetupNode.errorString());
  }

  return true;
}

void startRefreshSync() => beldex_wallet.startRefreshNative();

Future<bool> connectToNode() async => beldex_wallet.connecToNodeNative().good;

void setRefreshFromBlockHeight({required int height}) =>
    beldex_wallet.setRefreshFromBlockHeightNative(height);

void setRecoveringFromSeed({required bool isRecovery}) =>
    beldex_wallet.setRecoveringFromSeedNative(_boolToInt(isRecovery));

void _closeCurrentWalletSync(int _) => beldex_wallet.closeCurrentWalletNative();

/// Runs the blocking native wallet close on a background isolate. The native
/// close acquires the wallet's mutex and can block while the wallet is busy
/// (e.g. refreshing), which would freeze the UI thread if called synchronously
/// and cause an ANR.
Future<void> closeCurrentWalletAsync() =>
    compute<int, void>(_closeCurrentWalletSync, 0);

String getSecretViewKey() =>
    convertUTF8ToString(pointer: beldex_wallet.getSecretViewKeyNative());

String getPublicViewKey() =>
    convertUTF8ToString(pointer: beldex_wallet.getPublicViewKeyNative());

String getSecretSpendKey() =>
    convertUTF8ToString(pointer: beldex_wallet.getSecretSpendKeyNative());

String getPublicSpendKey() =>
    convertUTF8ToString(pointer: beldex_wallet.getPublicSpendKeyNative());

class SyncListener {
  SyncListener(this.onNewBlock, this.onNewTransaction);

  void Function(int, int, int, bool) onNewBlock;
  void Function() onNewTransaction;

  Timer? _updateSyncInfoTimer;
  bool _isStopped = true;
  bool _isTickRunning = false;
  int _cachedBlockchainHeight = 0;
  int _lastKnownBlockHeight = 0;

  Future<int> getNodeHeightOrUpdate(int baseHeight) async {
    if (_cachedBlockchainHeight < baseHeight || _cachedBlockchainHeight == 0) {
      _cachedBlockchainHeight = await getNodeHeight();
    }

    return _cachedBlockchainHeight;
  }

  void start() {
    _cachedBlockchainHeight = 0;
    _lastKnownBlockHeight = 0;
    _isStopped = false;
    _updateSyncInfoTimer ??=
        Timer.periodic(Duration(milliseconds: 1200), (_) async {
      // Skip if stopped, or if the previous tick is still waiting on native
      // calls, so ticks never pile up behind a slow wallet.
      if (_isStopped || _isTickRunning) {
        return;
      }
      _isTickRunning = true;
      try {
        await _tick();
      } finally {
        _isTickRunning = false;
      }
    });
  }

  // The wallet can be closed while any await below is pending, so check
  // _isStopped after each one before calling native code again.
  Future<void> _tick() async {
      final syncHeight = await getCurrentHeightAsync();
      if (_isStopped) return;

      final bchHeight = await getNodeHeightOrUpdate(syncHeight);
      if (_isStopped) return;

      if (_lastKnownBlockHeight == syncHeight) {
        return;
      }

      _lastKnownBlockHeight = syncHeight;
      final left = bchHeight - syncHeight;

      if (syncHeight < 0 || bchHeight < syncHeight) {
        return;
      }

      final refreshing = await isRefreshingAsync();
      if (_isStopped) return;
      print('refreshing --> $refreshing');
      if (!refreshing) {
        final hasNewTransaction = await isNewTransactionExistAsync();
        if (_isStopped) return;
        if (hasNewTransaction) {
          onNewTransaction.call();
        }
      }

      // 1. Actual new height; 2. Blocks left to finish; 3. Progress in percents; 4. true
      print('syncHeight, blockChainHeight, blockLeft, refreshing --> $syncHeight, $bchHeight, $left, $refreshing');
     /* if(left==0){
        onNewBlock?.call(syncHeight, left, ptc, false);
      }else{
        onNewBlock?.call(syncHeight, left, ptc, refreshing);
      }*/
      onNewBlock.call(syncHeight, bchHeight, left, refreshing);
  }

  void stop() {
    _isStopped = true;
    _updateSyncInfoTimer?.cancel();
    // Cleared so a later start() creates a new timer instead of reusing
    // the cancelled one.
    _updateSyncInfoTimer = null;
  }
}

SyncListener setListeners(void Function(int, int, int, bool) onNewBlock,
    void Function() onNewTransaction) {
  final listener = SyncListener(onNewBlock, onNewTransaction);
  beldex_wallet.setListenerNative();
  return listener;
}

void onStartup() => beldex_wallet.onStartupNative();

void _storeSync(Object _) => beldex_wallet.storeSync();

bool _setupNodeSync(Map args) {
  final address = args['address'] as String;
  final login = (args['login'] ?? '') as String;
  final password = (args['password'] ?? '') as String;
  final useSSL = args['useSSL'] as bool;
  final isLightWallet = args['isLightWallet'] as bool;

  return setupNodeSync(
      address: address,
      login: login,
      password: password,
      useSSL: useSSL,
      isLightWallet: isLightWallet);
}

bool _isConnected(Object _) => isConnectedSync();

bool isRefreshing() => isRefreshingSync();

bool _isRefreshingSync(int _) => isRefreshingSync();

/// Runs the blocking native read on a background isolate.
Future<bool> isRefreshingAsync() =>
    compute<int, bool>(_isRefreshingSync, 0);

int _getNodeHeight(Object _) => getNodeHeightSync();

void startRefresh() => startRefreshSync();

Future setupNode(
        {required String address,
        /*String login,
        String password,*/
        bool useSSL = false,
        bool isLightWallet = false}) =>
    compute<Map<String, Object>, void>(_setupNodeSync, {
      'address': address,
      /*'login': login,
      'password': password,*/
      'useSSL': useSSL,
      'isLightWallet': isLightWallet
    });

Future store() => compute<int, void>(_storeSync, 0);

Future<bool> isConnected() => compute(_isConnected, 0);

Future<int> getNodeHeight() => compute(_getNodeHeight, 0);

void rescanBlockchainAsync() => beldex_wallet.rescanBlockchainAsyncNative();
