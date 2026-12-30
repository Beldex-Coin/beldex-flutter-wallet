import 'dart:async';
import 'dart:ui' show Brightness, PlatformDispatcher;

import 'package:flutter/services.dart';
import 'package:hive/hive.dart';
import 'package:mobx/mobx.dart';
import 'package:beldex_wallet/src/domain/common/balance_display_mode.dart';
import 'package:beldex_wallet/src/domain/common/default_settings_migration.dart';
import 'package:beldex_wallet/src/domain/common/fiat_currency.dart';
import 'package:beldex_wallet/src/node/node.dart';
import 'package:beldex_wallet/src/node/node_list.dart';
import 'package:beldex_wallet/src/wallet/crypto_amount_format.dart';
import 'package:beldex_wallet/src/wallet/beldex/transaction/transaction_priority.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'settings_store.g.dart';

class SettingsStore = SettingsStoreBase with _$SettingsStore;

abstract class SettingsStoreBase with Store {
  SettingsStoreBase(
      {required this._sharedPreferences,
        required this._nodes,
        required FiatCurrency initialFiatCurrency,
        required BeldexTransactionPriority initialTransactionPriority,
        required BalanceDisplayMode initialBalanceDisplayMode,
        required AmountDetail initialBalanceDetail,
        required bool initialSaveRecipientAddress,
        required bool allowBiometricAuthenticationKey,
        required bool enableFiatCurrencyKey,
        required bool initialDarkTheme,
        required int initialPinLength,
        required String? initialLanguageOverride}):
        fiatCurrency = initialFiatCurrency,
        transactionPriority = initialTransactionPriority,
        balanceDisplayMode = initialBalanceDisplayMode,
        balanceDetail = initialBalanceDetail,
        shouldSaveRecipientAddress = initialSaveRecipientAddress,
        allowBiometricAuthentication = allowBiometricAuthenticationKey,
        enableFiatCurrency = enableFiatCurrencyKey,
        isDarkTheme = initialDarkTheme,
        defaultPinLength = initialPinLength,
        languageOverride = initialLanguageOverride
  {
    PackageInfo.fromPlatform().then(
        (PackageInfo packageInfo) => currentVersion = packageInfo.version);
  }

  static const currentNodeIdKey = 'current_node_id';
  static const currentFiatCurrencyKey = 'current_fiat_currency';
  static const currentTransactionPriorityKey = 'current_fee_priority';
  static const currentBalanceDisplayModeKey = 'current_balance_display_mode';
  static const currentBalanceDetailKey = 'current_balance_detail';
  static const shouldSaveRecipientAddressKey = 'save_recipient_address';
  static const allowBiometricAuthenticationKey =
      'allow_biometric_authentication';
  static const currentDarkTheme = 'dark_theme';
  static const currentPinLength = 'current_pin_length';
  static const currentLanguageOverride = 'language_code';
  static const enableFiatCurrencyKey = 'enable_fiat_currency';

  static Future<SettingsStore> load(
      {required SharedPreferences sharedPreferences,
        required Box<Node> nodes,
        required FiatCurrency initialFiatCurrency,
        required BeldexTransactionPriority initialTransactionPriority,
        required BalanceDisplayMode initialBalanceDisplayMode}) async {
    final currentFiatCurrency = FiatCurrency(
        symbol: sharedPreferences.getString(currentFiatCurrencyKey) ?? '');
    final currentTransactionPriority = BeldexTransactionPriority.deserialize(
        raw: sharedPreferences.getInt(currentTransactionPriorityKey) ?? 0);
    final currentBalanceDisplayMode = BalanceDisplayMode.deserialize(
        raw: sharedPreferences.getInt(currentBalanceDisplayModeKey));
    final currentBalanceDetail = AmountDetail.deserialize(
            sharedPreferences.getInt(currentBalanceDetailKey) ?? 0);
    final shouldSaveRecipientAddress =
        sharedPreferences.getBool(shouldSaveRecipientAddressKey) ?? false;
    final allowBiometricAuthentication =
        sharedPreferences.getBool(allowBiometricAuthenticationKey) ?? false;
    final enableFiatCurrency =
        sharedPreferences.getBool(enableFiatCurrencyKey) ?? false;

    final initialCurrentDarkMode =
        PlatformDispatcher.instance.platformBrightness == Brightness.dark;
    final savedDarkTheme =
        sharedPreferences.getBool(currentDarkTheme) ?? initialCurrentDarkMode;

    final defaultPinLength = sharedPreferences.getInt(currentPinLength) ?? 4;

    //final initialCurrentLocale = await Devicelocale.currentLocale;

    final store = SettingsStore(
        sharedPreferences: sharedPreferences,
        nodes: nodes,
        initialFiatCurrency: currentFiatCurrency,
        initialTransactionPriority: currentTransactionPriority,
        initialBalanceDisplayMode: currentBalanceDisplayMode,
        initialBalanceDetail: currentBalanceDetail,
        initialSaveRecipientAddress: shouldSaveRecipientAddress,
        allowBiometricAuthenticationKey: allowBiometricAuthentication,
        enableFiatCurrencyKey: enableFiatCurrency,
        initialDarkTheme: savedDarkTheme,
        initialPinLength: defaultPinLength,
        initialLanguageOverride: sharedPreferences.getString(currentLanguageOverride));

    await store.loadSettings();

    return store;
  }

  @observable
  Node? node;

  @observable
  FiatCurrency fiatCurrency;

  @observable
  BeldexTransactionPriority transactionPriority;

  @observable
  BalanceDisplayMode? balanceDisplayMode;

  @observable
  AmountDetail balanceDetail;

  @observable
  bool shouldSaveRecipientAddress;

  @observable
  bool allowBiometricAuthentication;

  @observable
  bool enableFiatCurrency;

  @observable
  bool isDarkTheme;

  @observable
  int defaultPinLength;

  @observable
  String? languageOverride;

  final SharedPreferences _sharedPreferences;
  final Box<Node> _nodes;
  late String currentVersion;

  @action
  Future setAllowBiometricAuthentication(
      {required bool allowBiometricAuthentication}) async {
    this.allowBiometricAuthentication = allowBiometricAuthentication;
    await _sharedPreferences.setBool(
        allowBiometricAuthenticationKey, allowBiometricAuthentication);
  }

  @action
  Future setEnableFiatCurrency({required bool enableFiatCurrency}) async {
    this.enableFiatCurrency = enableFiatCurrency;
    await _sharedPreferences.setBool(enableFiatCurrencyKey, enableFiatCurrency);
  }

  @action
  Future saveDarkTheme({required bool isDarkTheme}) async {
    this.isDarkTheme = isDarkTheme;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarIconBrightness:
        isDarkTheme ? Brightness.light : Brightness.dark,
        systemNavigationBarIconBrightness:
        isDarkTheme ? Brightness.light : Brightness.dark,
      ),
    );
    await _sharedPreferences.setBool(currentDarkTheme, isDarkTheme);
  }

  @action
  Future saveLanguageOverride(String? language) async {
    languageOverride = language;
    if (language == null) {
      await _sharedPreferences.remove(currentLanguageOverride);
    } else {
      await _sharedPreferences.setString(currentLanguageOverride, language);
    }
  }

  @action
  Future setCurrentNode(Node node) async {
    this.node = node;
    await _sharedPreferences.setInt(currentNodeIdKey, this.node!.key as int);
  }

  @action
  Future setCurrentFiatCurrency({required FiatCurrency currency}) async {
    fiatCurrency = currency;
    await _sharedPreferences.setString(
        currentFiatCurrencyKey, fiatCurrency.serialize());
  }

  @action
  Future setCurrentTransactionPriority(
      {required BeldexTransactionPriority priority}) async {
    transactionPriority = priority;
    await _sharedPreferences.setInt(
        currentTransactionPriorityKey, priority.serialize());
  }

  @action
  Future setCurrentBalanceDisplayMode(
      {required BalanceDisplayMode balanceDisplayMode}) async {
    this.balanceDisplayMode = balanceDisplayMode;
    await _sharedPreferences.setInt(
        currentBalanceDisplayModeKey, balanceDisplayMode.serialize());
  }

  @action
  Future setCurrentBalanceDetail({required AmountDetail balanceDetail}) async {
    this.balanceDetail = balanceDetail;
    await _sharedPreferences.setInt(
        currentBalanceDetailKey, balanceDetail.index);
  }

  @action
  Future setSaveRecipientAddress(
      {required bool shouldSaveRecipientAddress}) async {
    this.shouldSaveRecipientAddress = shouldSaveRecipientAddress;
    await _sharedPreferences.setBool(
        shouldSaveRecipientAddressKey, shouldSaveRecipientAddress);
  }

  Future loadSettings() async => node = await _fetchCurrentNode();

  @action
  Future setDefaultPinLength({required int pinLength}) async {
    defaultPinLength = pinLength;
    await _sharedPreferences.setInt(currentPinLength, pinLength);
  }

  Future<Node> _fetchCurrentNode() async {
    final id = _sharedPreferences.getInt(currentNodeIdKey);
    final savedNode = id == null ? null : _nodes.get(id);
    if (savedNode != null) {
      return savedNode;
    }

    if (_nodes.isEmpty) {
      await resetToDefault(_nodes, false);
    }

    if (_nodes.isEmpty) {
      throw StateError('No nodes are available to select.');
    }

    final fallbackNode = _nodes.values.first;
    final fallbackNodeKey = fallbackNode.key;
    if (fallbackNodeKey is! int) {
      throw StateError('The selected node does not have a valid Hive key.');
    }

    await _sharedPreferences.setInt(currentNodeIdKey, fallbackNodeKey);
    return fallbackNode;
  }

  Future setCurrentNodeToDefault() async {
    await changeCurrentNodeToDefault(
        sharedPreferences: _sharedPreferences, nodes: _nodes);
    await loadSettings();
  }

  /*DateFormat getCurrentDateFormat(
          {@required String formatUSA, @required String formatDefault}) =>
      currentLocale == 'en_US'
          ? DateFormat(formatUSA, languageCode)
          : DateFormat(formatDefault, languageCode);*/
}
