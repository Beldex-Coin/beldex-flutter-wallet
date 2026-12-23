import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_exchange_service.dart';
import 'dart:async';

import 'package:beldex_wallet/l10n.dart';
import 'package:beldex_wallet/src/screens/base_page.dart';
import 'package:beldex_wallet/src/stores/settings/settings_store.dart';
import 'package:beldex_wallet/src/domain/common/qr_scanner.dart';
import 'package:beldex_wallet/src/swap/provider/validate_address_provider.dart';
import 'package:beldex_wallet/src/swap/util/circular_progress_bar.dart';
import 'package:beldex_wallet/src/util/network_provider.dart';
import 'package:beldex_wallet/src/widgets/no_internet.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:keyboard_detection/keyboard_detection.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../../../palette.dart';
import '../../../routes.dart';
import '../api_client/get_exchange_amount_api_client.dart';
import '../exchange/exchange_manager.dart';
import '../exchange/models/exchange_rate.dart';
import '../provider/valdiate_extra_id_field_provider.dart';
import '../util/data_class.dart';
import '../util/utils.dart';
import 'number_stepper.dart';

class SwapWalletAddressPage extends BasePage {
  SwapWalletAddressPage({required this.exchangeData});

  final ExchangeData exchangeData;

  @override
  bool get isModalBackButton => false;

  @override
  String getTitle(AppLocalizations t) => t.swap;

  @override
  Color get textColor => Colors.white;

  @override
  Widget trailing(BuildContext context) {
    return Container();
  }

  @override
  Widget? leading(BuildContext context) {
    return leadingIcon(context);
  }

  @override
  Widget body(BuildContext context) {
    return SwapWalletAddressHome(exchangeData: exchangeData,);
  }
}

class SwapWalletAddressHome extends StatefulWidget {
  SwapWalletAddressHome({required this.exchangeData});

  final ExchangeData exchangeData;

  @override
  State<SwapWalletAddressHome> createState() => _SwapWalletAddressState();
}

class _SwapWalletAddressState extends State<SwapWalletAddressHome> {
  static const methodChannelPlatform = MethodChannel("io.beldex.wallet/beldex_wallet_channel");
  int currentStep = 2;
  int stepLength = 4;
  bool complete = false;

  void next() {
    if (currentStep <= stepLength) {
      goTo(currentStep + 1);
    }
  }

  void back() {
    if (currentStep > 1) {
      goTo(currentStep - 1);
    }
  }

  void goTo(int step) {
    setState(() => currentStep = step);
    if (currentStep > stepLength) {
      setState(() => complete = true);
    }
  }

  final _recipientAddressController = TextEditingController();
  final _destinationTagController = TextEditingController();
  final _refundWalletAddressController = TextEditingController();
  var showPrefixIcon = true;
  var acceptTermsAndConditions = false;
  late ValidateAddressProvider validateAddressProvider;
  RefundValidateAddressProvider? _refundValidateAddressProvider;
  late GetExchangeAmountApiClient getExchangeAmountApiClient;
  late NetworkProvider networkProvider;
  late StreamController<ExchangeRate> _getExchangeAmountStreamController;
  late Timer timer;
  late ExchangeData _exchangeData;
  late ValidateExtraIdFieldProvider validateExtraIdFieldProvider;
  String sendAmount = '';
  String from = '';
  String to = '';
  bool _isInitialized = false;
  bool _errorShown = false;

  String get _exchangeName =>
      _exchangeData.exchangeName ?? ExchangeManager.selectedType?.name ?? 'changelly';

  bool get _isQuickex => _exchangeName == 'quickex';

  bool get _isSwapspace => _exchangeName == 'swapspace';

  bool get _showRefundAddress => _isQuickex || _isSwapspace;

  /// Some SwapSpace partners will not take an order without a refund address.
  bool _refundRequired = false;

  bool get _refundValid {
    if (!_showRefundAddress) return true;
    if (_refundWalletAddressController.text.isEmpty) return !_refundRequired;
    return _refundValidateAddressProvider?.successState ?? true;
  }

  /// The partner behind the latest quote. With Quick exchange it can differ
  /// from the one first picked.
  String? _quotedPartner;

  Future<void> _loadRefundRequirement() async {
    final service = ExchangeManager.selectedService;
    final partner = _quotedPartner ?? _exchangeData.partner;
    if (service is! SwapspaceExchangeService || partner == null) return;
    try {
      final details = await service.getPartner(partner);
      final required =
          details?.requiresRefund(fixed: _exchangeData.fixed ?? false) ?? false;
      if (mounted) setState(() => _refundRequired = required);
    } catch (error) {
      // The exchange still rejects the order if the address is missing.
      print('refund requirement lookup failed: $error');
    }
  }

  final _focusWalletAddress = FocusNode();
  final _focusDestinationTag = FocusNode();
  late KeyboardDetectionController keyboardDetectionController;

  @override
  void initState() {
    _exchangeData = widget.exchangeData;
    sendAmount = _exchangeData.amountFrom ?? '';
    from = _exchangeData.from ?? '';
    to = _exchangeData.to ?? '';
    getExchangeAmountApiClient = GetExchangeAmountApiClient();
    _loadRefundRequirement();
    // Create a stream controller and exchange amount to the stream.
    _getExchangeAmountStreamController = StreamController<ExchangeRate>();
    Future.delayed(Duration(seconds: 2), () {
      callGetExchangeAmountApi(getExchangeAmountApiClient, _exchangeData.amountFrom);
      if (!mounted) return;
      timer = Timer.periodic(Duration(seconds: 30), (timer) {
        if (!mounted && !networkProvider.isConnected) return;
        callGetExchangeAmountApi(getExchangeAmountApiClient, sendAmount);
      }); // Start adding getExchangeAmount api result to the stream.
    });
    keyboardDetectionController = KeyboardDetectionController(
      onChanged: (value) {
        if(value == KeyboardState.hidden){
          _focusWalletAddress.unfocus();
          _focusDestinationTag.unfocus();
        }
      },
    );
    super.initState();
  }

  void callGetExchangeAmountApi(
      GetExchangeAmountApiClient getExchangeAmountApiClient, String? amountFrom) {
    getExchangeAmountApiClient.getExchangeAmountData(context,
        {'from': _exchangeData.from ?? '', 'fromNetwork': _exchangeData.fromProtocol ?? '', "to": _exchangeData.to ?? '', 'toNetwork': _exchangeData.toProtocol ?? '', "amountFrom": amountFrom ?? '',
          if (_exchangeData.partner != null) 'partner': _exchangeData.partner!,
          if (_exchangeData.fixed != null) 'fixed': '${_exchangeData.fixed}',
          'quick': '${_exchangeData.quick}'}).then((value) {
      final quoted = value?.partner;
      if (mounted && quoted != null && quoted != (_quotedPartner ?? _exchangeData.partner)) {
        _quotedPartner = quoted;
        _loadRefundRequirement();
      }
      if (value != null && !_getExchangeAmountStreamController.isClosed) {
        _getExchangeAmountStreamController.sink.add(value);
      }
    }).catchError((Object error) {
      print('get exchange amount api error: $error');
      if (!_getExchangeAmountStreamController.isClosed) {
        _getExchangeAmountStreamController.addError(error);
      }
    });
  }

  bool isNextButtonEnabled(String minimumAmount, String maximumAmount, BuildContext context, NetworkProvider networkProvider){
    final refundValid = _refundValid;
    if(validateExtraIdFieldProvider.showMemo){
      if(_destinationTagController.text.isEmpty){
        return false;
      }else {
        return acceptTermsAndConditions &&
            !validateAddressProvider.loading &&
            _recipientAddressController.text.isNotEmpty &&
            validateAddressProvider.successState && refundValid && (minimumAmount.trim().isEmpty && maximumAmount.trim().isEmpty) && networkProvider.isConnected;
      }
    }else{
      return acceptTermsAndConditions && !validateAddressProvider.loading && _recipientAddressController.text.isNotEmpty && validateAddressProvider.successState && refundValid && (minimumAmount.trim().isEmpty && maximumAmount.trim().isEmpty) && networkProvider.isConnected;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final settingsStore = Provider.of<SettingsStore>(context);
    final scrollController = ScrollController(keepScrollOffset: true);
    return KeyboardDetection(
      controller: keyboardDetectionController,
      child: GestureDetector(
        onTap: () {
          _focusWalletAddress.unfocus();
          _focusDestinationTag.unfocus();
        },
        child: Consumer<NetworkProvider>(builder: (context,networkProvider,child){
          this.networkProvider = networkProvider;
          return StreamBuilder<ExchangeRate>(
            stream: _getExchangeAmountStreamController.stream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: circularProgressBar(Color(0xff0BA70F), 4.0)); // Display a loading indicator when waiting for data.
              } else if (snapshot.hasError || !snapshot.hasData || !networkProvider.isConnected) {
                return noInternet(settingsStore, screenWidth, tr(context)); // Display an error message if an error occurs. or Display a message when no data is available.
              } else {
                return body(screenWidth, screenHeight, settingsStore,
                    scrollController, snapshot.data!, networkProvider);
              }
            },
          );
        }
        ),
      ),
    );
  }

  Widget body(
    double screenWidth,
    double screenHeight,
    SettingsStore settingsStore,
    ScrollController scrollController,
    ExchangeRate exchangeRateData, NetworkProvider networkProvider,
  ) {
    //GetExchangeAmount
    var exchangeRate = "---";
    var serviceFee = "---";
    var networkFee = "---";
    var getAmount = "---";
    var minimumAmount = "";
    var maximumAmount = "";
    sendAmount = toStringAsFixed(exchangeRateData.amountFrom.toString());
    exchangeRate = toStringAsFixed(exchangeRateData.rate.toString());
    serviceFee = toStringAsFixed(exchangeRateData.platformFee.toString());
    networkFee = toStringAsFixed(exchangeRateData.networkFee?.toString() ?? '0');
    getAmount = toStringAsFixed(exchangeRateData.amountTo.toString());
    from = exchangeRateData.from.toString();
    to = exchangeRateData.to.toString();
    if (exchangeRateData.minAmount != null && exchangeRateData.minAmount!.isNotEmpty) {
      minimumAmount = exchangeRateData.minAmount!;
    }
    if (exchangeRateData.maxAmount != null && exchangeRateData.maxAmount!.isNotEmpty) {
      maximumAmount = exchangeRateData.maxAmount!;
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 15),
          child: NumberStepper(
            totalSteps: stepLength,
            width: MediaQuery.sizeOf(context).width,
            curStep: currentStep,
            stepCompleteColor: Colors.blue,
            currentStepColor: Color(0xff20D030),
            inactiveColor: Color(0xffbababa),
            lineWidth: 2,
          ),
        ),
        Expanded(
          child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
            return SingleChildScrollView(
                child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Card(
                  margin:
                      EdgeInsetsDirectional.only(top: 15, start: 10, end: 10, bottom: 15),
                  elevation: 0,
                  color: settingsStore.isDarkTheme
                      ? Color(0xff24242f)
                      : Color(0xfff3f3f3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Container(
                    padding: const EdgeInsetsDirectional.all(15.0),
                    width: screenWidth,
                    height: double.infinity,
                    child: walletAddressScreen(settingsStore,
                        exchangeRate, serviceFee, networkFee, getAmount, minimumAmount, maximumAmount, networkProvider),
                  ),
                ),
              ),
            ));
          }),
        ),
      ],
    );
  }

  Widget walletAddressScreen(
      SettingsStore settingsStore,
      String exchangeRate,
      String serviceFee,
      String networkFee,
      String getAmount, String minimumAmount, String maximumAmount, NetworkProvider networkProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        pairsWidget(settingsStore: settingsStore, from: from, to: to),
        //Wallet Address Title
        Text(
          tr(context).walletAddress,
          style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: settingsStore.isDarkTheme
                  ? Color(0xffFFFFFF)
                  : Color(0xff060606)),
        ),
        //Recipient Address Title / Destination wallet Address Title
        Container(
          margin: EdgeInsetsDirectional.only(top: 15, bottom: 10),
          child: Text(
            tr(context).transaction_details_recipient_address,
            //'Destination wallet Address',
            textAlign: TextAlign.start,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: settingsStore.isDarkTheme
                    ? Color(0xffFFFFFF)
                    : Color(0xff060606)),
          ),
        ),
        Container(
          margin: EdgeInsetsDirectional.only(bottom: 10,),
          padding: EdgeInsetsDirectional.all(10),
          decoration: BoxDecoration(
              border: Border.all(
                  color: settingsStore.isDarkTheme
                      ? Color(0xff484856)
                      : Color(0xffDADADA)),
              borderRadius: BorderRadius.circular(10)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 3.0),
                child: Icon(Icons.info_outline, size: 15, color: settingsStore.isDarkTheme
                    ? Color(0xffD1D1D3)
                    : Color(0xff737373)),
              ),
              SizedBox(width: 8,),
              Expanded(
                child: Text(
                  tr(context).swap_correct_chain_address(networkWithLowercase(_exchangeData.toBlockChain)),
                  softWrap: true,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.normal,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffAFAFBE)
                          : Color(0xff333333)
                  ),
                ),
              ),
            ],
          ),
        ),
        //Recipient Address TextFormField / Destination wallet Address TextFormField
        Consumer<ValidateAddressProvider>(
          builder: (context, validateAddressProvider, child) {
            this.validateAddressProvider = validateAddressProvider;
            _isInitialized = true;
            if(validateAddressProvider.error != null && !_errorShown) {
              _errorShown = true;
              Fluttertoast.showToast(
                msg: tr(context).networkErrorCheckConnection,
                toastLength: Toast.LENGTH_SHORT,
                gravity: ToastGravity.BOTTOM,
                textColor: Colors.white,
                backgroundColor: Color(0xff8B1C1C),
              );
            }
            if (validateAddressProvider.loading == false) {
              if (validateAddressProvider.data != null) {
                WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
                  final message = validateAddressProvider.data?.message;
                  final localizedMessage = (message == null || message.trim().isEmpty)
                      ? tr(context).invalidAddress
                      : message;
                  validateAddressProvider.setSuccessState(
                      validateAddressProvider.data?.result ?? false);
                  validateAddressProvider.setErrorMessage(localizedMessage);
                });
              }
            }
            return Column(
              children: [
                Container(
                  padding: EdgeInsetsDirectional.only(start: 5, end: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: settingsStore.isDarkTheme
                        ? Color(0xff24242f)
                        : Color(0xfff3f3f3),
                    border: Border.all(
                      color: !validateAddressProvider.getSuccessState()
                          ? Colors.red
                          : Color(0xff333343),
                    ),
                  ),
                  child: TextFormField(
                    focusNode: _focusWalletAddress,
                    controller: _recipientAddressController,
                    style: TextStyle(
                        backgroundColor: Colors.transparent,
                        fontSize: 14.0,
                        fontWeight: FontWeight.normal,
                        color:
                            Theme.of(context).primaryTextTheme.bodySmall!.color),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                    ],
                    textAlignVertical: TextAlignVertical(y: 0.0),
                    decoration: InputDecoration(
                        border: InputBorder.none,
                        prefixIcon: Container(
                            margin: EdgeInsetsDirectional.only(end: 3, top: 5, bottom: 3,),
                            padding: EdgeInsetsDirectional.all(10),
                            decoration: BoxDecoration(
                                color: settingsStore.isDarkTheme
                                    ? Color(0xff333343)
                                    : Color(0xffEBEBEB),
                                borderRadius:
                                    BorderRadius.all(Radius.circular(8))),
                            child: Text(
                              _exchangeData.toProtocol ?? "---",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: settingsStore.isDarkTheme
                                      ? Color(0xffFFFFFF)
                                      : Color(0xff060606)),
                            )),
                        suffixIcon: validateAddressProvider.loading &&
                                _recipientAddressController.text.isNotEmpty
                            ? Container(
                                width: 15.0,
                                height: 15.0,
                                margin: EdgeInsetsDirectional.all(10),
                                padding: EdgeInsetsDirectional.all(0),
                                child: circularProgressBar(Color(0xff0BA70F), 2.0))
                            : InkWell(
                                onTap: () async => _presentQRScanner(
                                    context, validateAddressProvider,to, ),
                                child: Container(
                                  width: 10,
                                  margin: EdgeInsetsDirectional.only(top: 5, bottom: 3, start: 3),
                                  padding: EdgeInsetsDirectional.all(10),
                                  decoration: BoxDecoration(
                                      color: settingsStore.isDarkTheme
                                          ? Color(0xff333343)
                                          : Color(0xffEBEBEB),
                                      borderRadius:
                                          BorderRadius.all(Radius.circular(8))),
                                  child: SvgPicture.asset(
                                    'assets/images/swap/scan_qr.svg',
                                    colorFilter: ColorFilter.mode(settingsStore.isDarkTheme
                                        ? Color(0xffA9A9CD)
                                        : Color(0xff222222), BlendMode.srcIn),
                                    width: 10,
                                    height: 10,
                                  ),
                                )),
                        hintStyle: TextStyle(
                            backgroundColor: Colors.transparent,
                            fontSize: 14.0,
                            fontWeight: FontWeight.normal,
                            color: Colors.grey.withValues(alpha: 0.6)),
                        hintText: tr(context).swap_enter_recipient_address(to.toUpperCase()),
                        errorStyle: TextStyle(backgroundColor: Colors.transparent,height: 0.1)),
                    onChanged: (value) {
                      if (value.isNotEmpty) {
                        WidgetsBinding.instance
                            .addPostFrameCallback((timeStamp) {
                          validateAddressProvider.setRecipientAddress(value);
                          validateAddressProvider.validateAddressData(context, {
                            "currency": to,
                            "address": value,
                            "network": _exchangeData.toProtocol ?? "",
                            "extraId": _exchangeData.extraIdName ?? ""
                          });
                        });
                      } else {
                        WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
                          validateAddressProvider.setSuccessState(true);
                          validateAddressProvider.setErrorMessage('');
                        });
                      }
                    },
                  ),
                ),
                Visibility(
                  visible: !validateAddressProvider.getSuccessState() &&
                      validateAddressProvider.getErrorMessage().trim().isNotEmpty,
                  child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        validateAddressProvider.getErrorMessage(),
                        style: TextStyle(
                            backgroundColor: Colors.transparent,
                            color: Colors.red),
                      )),
                ),
                SizedBox(height: 10)
              ],
            );
          },
        ),
        //Refund wallet Address Title
        Visibility(
          visible: _showRefundAddress,
          child: Container(
            margin: EdgeInsetsDirectional.only(top: 10, start: 10, bottom: 10),
            child: Text(
              tr(context).swap_refund_wallet_address,
              textAlign: TextAlign.start,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.normal,
                  color: settingsStore.isDarkTheme
                      ? Color(0xffFFFFFF)
                      : Color(0xff060606)),
            ),
          ),
        ),
        Visibility(
          visible: _showRefundAddress && _refundRequired,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 10, bottom: 8),
            child: Text(
              tr(context).swap_refund_required(_quotedPartner ?? _exchangeData.partner ?? ''),
              style: TextStyle(fontSize: 12, color: Color(0xff77778B)),
            ),
          ),
        ),
        //Refund wallet Address TextFormField with validation
        Visibility(
          visible: _showRefundAddress,
          child: Consumer<RefundValidateAddressProvider>(
            builder: (context, refundValidator, child) {
              _refundValidateAddressProvider = refundValidator;
              if (refundValidator.loading == false && refundValidator.data != null) {
                WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
                  final message = refundValidator.data?.message;
                  final localizedMessage = (message == null || message.trim().isEmpty)
                      ? tr(context).invalidAddress
                      : message;
                  refundValidator.setSuccessState(refundValidator.data?.result ?? false);
                  refundValidator.setErrorMessage(localizedMessage);
                });
              }
              return Column(
                children: [
                  Container(
                    margin: EdgeInsetsDirectional.only(bottom: 5),
                    padding: EdgeInsetsDirectional.only(start: 5, end: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: settingsStore.isDarkTheme
                          ? Color(0xff24242f)
                          : Color(0xfff3f3f3),
                      border: Border.all(
                        color: !refundValidator.getSuccessState()
                            ? Colors.red
                            : Color(0xff333343),
                      ),
                    ),
                    child: TextFormField(
                      controller: _refundWalletAddressController,
                      style: TextStyle(
                          backgroundColor: Colors.transparent,
                          fontSize: 14.0,
                          fontWeight: FontWeight.normal,
                          color: Theme.of(context).primaryTextTheme.bodySmall!.color),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                      ],
                      textAlignVertical: TextAlignVertical(y: 0.0),
                      decoration: InputDecoration(
                          border: InputBorder.none,
                          prefixIcon: Container(
                              margin: EdgeInsetsDirectional.only(end: 3, top: 5, bottom: 3),
                              padding: EdgeInsetsDirectional.all(10),
                              decoration: BoxDecoration(
                                  color: settingsStore.isDarkTheme
                                      ? Color(0xff333343)
                                      : Color(0xffEBEBEB),
                                  borderRadius: BorderRadius.all(Radius.circular(8))),
                              child: Text(
                                _exchangeData.fromProtocol ?? "---",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: settingsStore.isDarkTheme
                                        ? Color(0xffFFFFFF)
                                        : Color(0xff060606)),
                              )),
                          suffixIcon: refundValidator.loading &&
                                  _refundWalletAddressController.text.isNotEmpty
                              ? Container(
                                  width: 15.0,
                                  height: 15.0,
                                  margin: EdgeInsetsDirectional.all(10),
                                  padding: EdgeInsetsDirectional.all(0),
                                  child: circularProgressBar(Color(0xff0BA70F), 2.0))
                              : InkWell(
                                  onTap: () async => _presentRefundQRScanner(
                                      context, refundValidator, from),
                                  child: Container(
                                    width: 10,
                                    margin: EdgeInsetsDirectional.only(top: 5, bottom: 3, start: 3),
                                    padding: EdgeInsetsDirectional.all(10),
                                    decoration: BoxDecoration(
                                        color: settingsStore.isDarkTheme
                                            ? Color(0xff333343)
                                            : Color(0xffEBEBEB),
                                        borderRadius: BorderRadius.all(Radius.circular(8))),
                                    child: SvgPicture.asset(
                                      'assets/images/swap/scan_qr.svg',
                                      colorFilter: ColorFilter.mode(settingsStore.isDarkTheme
                                          ? Color(0xffA9A9CD)
                                          : Color(0xff222222), BlendMode.srcIn),
                                      width: 10,
                                      height: 10,
                                    ),
                                  )),
                          hintStyle: TextStyle(
                              backgroundColor: Colors.transparent,
                              fontSize: 14.0,
                              fontWeight: FontWeight.normal,
                              color: Colors.grey.withValues(alpha: 0.6)),
                          hintText: tr(context).swap_enter_refund_address((from).toUpperCase()),
                          errorStyle: TextStyle(backgroundColor: Colors.transparent, height: 0.1)),
                      onChanged: (value) {
                        if (value.isNotEmpty) {
                          WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
                            refundValidator.setRecipientAddress(value);
                            refundValidator.validateAddressData(context, {
                              "currency": from,
                              "address": value,
                              "network": _exchangeData.fromProtocol ?? "",
                              "extraId": ""
                            });
                          });
                        } else {
                          WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
                            refundValidator.setSuccessState(true);
                            refundValidator.setErrorMessage('');
                          });
                        }
                      },
                    ),
                  ),
                  Visibility(
                    visible: !refundValidator.getSuccessState() &&
                        refundValidator.getErrorMessage().trim().isNotEmpty,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(start: 10, top: 5),
                        child: Text(
                          refundValidator.getErrorMessage(),
                          style: TextStyle(
                            fontSize: 12,
                            color: BeldexPalette.red,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),

        Consumer<ValidateExtraIdFieldProvider>(
          builder: (context, validateExtraIdFieldProvider, child) {
            this.validateExtraIdFieldProvider = validateExtraIdFieldProvider;
            return Column(
              children: [
                //Extra Id Name Info
                Visibility(
                  visible: _exchangeData.extraIdName != null && _exchangeData.extraIdName!.isNotEmpty,
                  child: Container(
                      margin: EdgeInsetsDirectional.only(bottom: 20),
                      padding: EdgeInsetsDirectional.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        color: Colors.transparent,
                        border: Border.all(
                          color: settingsStore.isDarkTheme
                              ? Color(0xff41415B)
                              : Color(0xFFDADADA),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsetsDirectional.only(top: 3.0),
                                child: Icon(Icons.info_outline,
                                    size: 15,
                                    color: settingsStore.isDarkTheme
                                        ? Color(0xffD1D1DB)
                                        : Color(0xff737373)),
                              ),
                              SizedBox(
                                width: 8,
                              ),
                              Expanded(
                                child: Text(
                                  tr(context).swap_extra_id_info(_exchangeData.extraIdName ?? '', to.toUpperCase()),
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.normal,
                                      color: settingsStore.isDarkTheme
                                          ? Color(0xffAFAFBE)
                                          : Color(0xff737373)),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(
                            height: 10,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              InkWell(
                                onTap: () {
                                  _destinationTagController.clear();
                                  validateExtraIdFieldProvider.setShowErrorBorder(false);
                                  validateExtraIdFieldProvider.setErrorMessage("");
                                  validateExtraIdFieldProvider.setShowMemo(!validateExtraIdFieldProvider.getShowMemo());
                                },
                                child: Icon(
                                    validateExtraIdFieldProvider.getShowMemo()
                                        ? Icons.check_box_outlined
                                        : Icons.check_box_outline_blank,
                                    size: 15,
                                    color: validateExtraIdFieldProvider.getShowMemo()
                                        ? Color(0xff20D030)
                                        : settingsStore.isDarkTheme
                                        ? Color(0xffFFFFFF)
                                        : Color(0xff222222)),
                              ),
                              SizedBox(
                                width: 8,
                              ),
                              Expanded(
                                child: Text(
                                  tr(context).swap_my_wallet_requires_extra_id(_exchangeData.extraIdName ?? ''),
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400,
                                      color: settingsStore.isDarkTheme
                                          ? Color(0xffFFFFFF)
                                          : Color(0xff222222)),
                                ),
                              ),
                            ],
                          ),
                        ],
                      )),
                ),
                //Extra Id Name TextFormField
                Visibility(
                  visible: validateExtraIdFieldProvider.getShowMemo(),
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsetsDirectional.only(start: 10, end: 5, top: 5, bottom: 5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: settingsStore.isDarkTheme
                              ? Color(0xff24242f)
                              : Color(0xfff3f3f3),
                          border: Border.all(
                            color: validateExtraIdFieldProvider.getShowErrorBorder()
                                ? Colors.red
                                : Color(0xff333343),
                          ),
                        ),
                        child: TextFormField(
                          focusNode: _focusDestinationTag,
                          style: TextStyle(
                              fontSize: 14.0,
                              fontWeight: FontWeight.normal,
                              color: Theme.of(context).primaryTextTheme.bodySmall!.color),
                          controller: _destinationTagController,
                          keyboardType:
                          TextInputType.numberWithOptions(signed: false, decimal: true),
                          inputFormatters: [
                            TextInputFormatter.withFunction((oldValue, newValue) {
                              final regEx = RegExp(r'^\d*\.?\d*');
                              final newString = regEx.stringMatch(newValue.text) ?? '';
                              return newString == newValue.text ? newValue : oldValue;
                            }),
                            FilteringTextInputFormatter.deny(RegExp('[-, ]'))
                          ],
                          textInputAction: TextInputAction.done,
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintStyle: TextStyle(
                                fontSize: 14.0,
                                fontWeight: FontWeight.normal,
                                color: Colors.grey.withValues(alpha: 0.6)),
                            hintText: tr(context).swap_enter_extra_id(_exchangeData.extraIdName ?? ''),
                            errorStyle: TextStyle(backgroundColor: Colors.transparent, color: BeldexPalette.red),
                          ),
                          onChanged: (value){
                            if(value.isEmpty){
                              validateExtraIdFieldProvider.setShowErrorBorder(true);
                              validateExtraIdFieldProvider.setErrorMessage(tr(context).swap_please_enter_extra_id(_exchangeData.extraIdName ?? ''));
                            }else{
                              validateExtraIdFieldProvider.setErrorMessage("");
                              validateExtraIdFieldProvider.setShowErrorBorder(false);
                            }
                          },
                        ),
                      ),
                      Visibility(
                        visible:validateExtraIdFieldProvider.getErrorMessage().isNotEmpty,
                        child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              validateExtraIdFieldProvider.getErrorMessage(),
                              style: TextStyle(
                                  backgroundColor: Colors.transparent,
                                  color: Colors.red),
                            )),
                      ),
                      SizedBox(height: 10,)
                    ],
                  ),
                ),
              ],
            );
          },
        ),

        Visibility(
          visible: minimumAmount.trim().isNotEmpty || maximumAmount.trim().isNotEmpty,
          child: Container(
            margin: EdgeInsetsDirectional.only(bottom: 5.0, top: 5.0),
            decoration: BoxDecoration(
                color: Color(0xff00AD07).withAlpha(25),
                borderRadius: BorderRadius.all(Radius.circular(8))),
            child: InkWell(
              onTap: networkProvider.isConnected ? () {
                if(minimumAmount.trim().isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
                    //Get Exchange Amount API Call
                    callGetExchangeAmountApi(getExchangeAmountApiClient, minimumAmount);
                  });
                } else if(maximumAmount.trim().isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
                    //Get Exchange Amount API Call
                    callGetExchangeAmountApi(getExchangeAmountApiClient, maximumAmount);
                  });
                }
              } : null,
              child: Padding(
                padding: const EdgeInsetsDirectional.all(8.0),
                child: RichText(
                  textAlign: TextAlign.start,
                  text: TextSpan(
                      text: minimumAmount.trim().isNotEmpty ? tr(context).swap_minimum_amount_changed : maximumAmount.trim().isNotEmpty ? tr(context).swap_maximum_amount_changed : '',
                      style: TextStyle(
                          backgroundColor: Colors.transparent,
                          color: settingsStore.isDarkTheme
                              ? Color(0xffFFFFFF)
                              : Color(0xff222222),
                          fontSize: 13,
                          fontWeight: FontWeight.normal),
                      children: [
                        TextSpan(
                            text: minimumAmount.trim().isNotEmpty ?'${toStringAsFixed(minimumAmount)} $from':maximumAmount.trim().isNotEmpty ?'${toStringAsFixed(maximumAmount)} $from':'',
                            style: TextStyle(
                                backgroundColor: Colors.transparent,
                                decoration: TextDecoration.underline,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: settingsStore.isDarkTheme
                                    ? Color(0xffFFFFFF)
                                    : Color(0xff222222)))
                      ]),
                ),
              ),
            ),
          ),
        ),
        //Transaction Preview
        Container(
          margin: EdgeInsetsDirectional.only(start: 10.0, bottom: 10.0, top: 5.0),
          child: Text(
            tr(context).swap_transaction_preview,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: settingsStore.isDarkTheme
                    ? Color(0xffFFFFFF)
                    : Color(0xff060606)),
          ),
        ),
        Table(
          border: TableBorder(
            top: BorderSide(
                width: 1,
                color: settingsStore.isDarkTheme
                    ? Color(0xff484856)
                    : Color(0xffDADADA),
                style: BorderStyle.solid),
            left: BorderSide(
                width: 1,
                color: settingsStore.isDarkTheme
                    ? Color(0xff484856)
                    : Color(0xffDADADA),
                style: BorderStyle.solid),
            right: BorderSide(
                width: 1,
                color: settingsStore.isDarkTheme
                    ? Color(0xff484856)
                    : Color(0xffDADADA),
                style: BorderStyle.solid),
            verticalInside: BorderSide(
                width: 1,
                color: settingsStore.isDarkTheme
                    ? Color(0xff484856)
                    : Color(0xffDADADA),
                style: BorderStyle.solid),
          ),
          children: [
            //Floating Exchange Rate
            TableRow(children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 10.0, start: 10.0),
                child: Text(
                  tr(context).youSend,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffAFAFBE)
                          : Color(0xff737373)),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsetsDirectional.only(top: 10.0, start: 10.0, end: 10.0),
                child: Text(
                  '$sendAmount ${from.toUpperCase()}',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffEBEBEB)
                          : Color(0xff222222)),
                ),
              )
            ]),
            TableRow(children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 10.0, start: 10.0),
                child: Text(
                  tr(context).swap_exchange_rate,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffAFAFBE)
                          : Color(0xff737373)),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsetsDirectional.only(top: 10.0, start: 10.0, end: 10.0),
                child: Text(
                  '1 ${from.toUpperCase()} ~ $exchangeRate ${to.toUpperCase()}',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffEBEBEB)
                          : Color(0xff222222)),
                ),
              )
            ]),
            TableRow(children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 10.0, start: 10.0),
                child: Text(
                  tr(context).swap_service_fee,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffAFAFBE)
                          : Color(0xff737373)),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsetsDirectional.only(top: 10.0, start: 10.0, end: 10.0),
                child: Text(
                  '$serviceFee ${to.toUpperCase()}',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffEBEBEB)
                          : Color(0xff222222)),
                ),
              )
            ]),
            TableRow(children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 10.0, start: 10.0),
                child: Text(
                  tr(context).swap_network_fee,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffAFAFBE)
                          : Color(0xff737373)),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.all(10.0),
                child: Text(
                  '$networkFee ${to.toUpperCase()}',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffEBEBEB)
                          : Color(0xff222222)),
                ),
              )
            ]),

            //Fixed Exchange Rate
            /*if (false)
              TableRow(children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 10.0, start: 10.0),
                  child: Text(
                    'Fixed rate',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: settingsStore.isDarkTheme
                            ? Color(0xffAFAFBE)
                            : Color(0xff737373)),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsetsDirectional.only(top: 10.0, start: 10.0, end: 10.0),
                  child: Column(
                    children: [
                      Text('1 ETH ~ 2,518.97904761 XRP',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xffEBEBEB)
                                  : Color(0xff222222))),
                      Text('The fixed rate is updated every 30 Seconds',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.normal,
                              color: settingsStore.isDarkTheme
                                  ? Color(0xffAfAFBE)
                                  : Color(0xff737373)))
                    ],
                  ),
                )
              ]),
            if (false)
              TableRow(children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 10.0, start: 10.0),
                  child: Text(
                    'Network fee',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: settingsStore.isDarkTheme
                            ? Color(0xffAFAFBE)
                            : Color(0xff737373)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.all(10.0),
                  child: Text(
                    'All fees included in the rate',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: settingsStore.isDarkTheme
                            ? Color(0xffEBEBEB)
                            : Color(0xff222222)),
                  ),
                )
              ]),*/
          ],
        ),
        Table(
          border: TableBorder.symmetric(
            outside: BorderSide(
                width: 1,
                color: settingsStore.isDarkTheme
                    ? Color(0xff484856)
                    : Color(0xffDADADA),
                style: BorderStyle.solid),
            inside: BorderSide(
                width: 1,
                color: settingsStore.isDarkTheme
                    ? Color(0xff484856)
                    : Color(0xffDADADA),
                style: BorderStyle.solid),
          ),
          children: [
            TableRow(children: [
              Padding(
                padding:
                    const EdgeInsetsDirectional.only(top: 10.0, start: 10.0, bottom: 10.0),
                child: Text(
                  tr(context).swap_you_get,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffAFAFBE)
                          : Color(0xff737373)),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.all(10.0),
                child: Text(
                  '~ $getAmount ${to.toUpperCase()}',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffEBEBEB)
                          : Color(0xff222222)),
                ),
              )
            ]),
          ],
        ),

        Container(
          margin:
              EdgeInsetsDirectional.only(top: 10.0, start: 5.0, end: 5.0, bottom: 10.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              InkWell(
                onTap: () {
                  setState(() {
                    acceptTermsAndConditions = !acceptTermsAndConditions;
                  });
                },
                child: Icon(
                    acceptTermsAndConditions
                        ? Icons.check_box_outlined
                        : Icons.check_box_outline_blank,
                    size: 20,
                    color: acceptTermsAndConditions
                        ? Color(0xff20D030)
                        : settingsStore.isDarkTheme
                            ? Color(0xffFFFFFF)
                            : Color(0xff222222)),
              ),
              SizedBox(
                width: 5,
              ),
              Expanded(
                child: RichText(
                    text: TextSpan(
                        text: tr(context).swap_i_agree_with,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: settingsStore.isDarkTheme
                                ? Color(0xffFFFFFF)
                                : Color(0xff222222)),
                        children: [
                      TextSpan(
                        text: tr(context).swap_terms_of_use,
                        recognizer: TapGestureRecognizer()..onTap =() async {
                          await openUrl(methodChannelPlatform: methodChannelPlatform, url: termsOfUseUrl(_isQuickex, isSwapspace: _isSwapspace));
                        },
                        style: TextStyle(
                            decoration: TextDecoration.underline,
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: settingsStore.isDarkTheme
                                ? Color(0xffFFFFFF)
                                : Color(0xff222222)),
                      ),
                      TextSpan(
                        text: tr(context).swap_and,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: settingsStore.isDarkTheme
                                ? Color(0xffFFFFFF)
                                : Color(0xff222222)),
                      ),
                      TextSpan(
                        text: tr(context).swap_privacy_policy,
                        recognizer: TapGestureRecognizer()..onTap =() async {
                          await openUrl(methodChannelPlatform: methodChannelPlatform, url: privacyPolicyUrl(_isQuickex, isSwapspace: _isSwapspace));
                        },
                        style: TextStyle(
                            decoration: TextDecoration.underline,
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: settingsStore.isDarkTheme
                                ? Color(0xffFFFFFF)
                                : Color(0xff222222)),
                      )
                    ])),
              ),
            ],
          ),
        ),
        //Exchange Button
        Consumer<ValidateAddressProvider>(
          builder: (context, validateAddressProvider, child) {
            return Consumer<ValidateExtraIdFieldProvider>(
              builder: (context, validateExtraIdFieldProvider, child) {
                this.validateExtraIdFieldProvider = validateExtraIdFieldProvider;
                return Align(
                  alignment: Alignment.center,
                  child: ElevatedButton(
                    onPressed: () {
                      final refundValid = _refundValid;
                      if(validateExtraIdFieldProvider.showMemo){
                        if(_destinationTagController.text.isEmpty){
                          validateExtraIdFieldProvider.setShowErrorBorder(true);
                          validateExtraIdFieldProvider.setErrorMessage(tr(context).swap_please_enter_extra_id(_exchangeData.extraIdName ?? ''));
                        }else {
                          if (acceptTermsAndConditions && !validateAddressProvider.loading && _recipientAddressController.text.isNotEmpty && validateAddressProvider.successState && refundValid && (minimumAmount.trim().isEmpty && maximumAmount.trim().isEmpty) && networkProvider.isConnected) {
                            //Navigate to Payment Screen
                            Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
                                Routes.swapPayment, (route) => route.isFirst, arguments: ExchangeDataWithRecipientAddress(_exchangeData.from, _exchangeData.to, _exchangeData.amountFrom, _destinationTagController.text, _recipientAddressController.text, _exchangeData.fromBlockChain, _exchangeData.toBlockChain, fromProtocol: _exchangeData.fromProtocol, toProtocol: _exchangeData.toProtocol, refundAddress: _showRefundAddress ? _refundWalletAddressController.text : '', exchangeName: _exchangeData.exchangeName, partner: _exchangeData.partner, fixed: _exchangeData.fixed, direction: _exchangeData.direction, rateId: _exchangeData.rateId, quick: _exchangeData.quick));
                          }
                        }
                      }else{
                        if(acceptTermsAndConditions && !validateAddressProvider.loading && _recipientAddressController.text.isNotEmpty && validateAddressProvider.successState && refundValid && (minimumAmount.trim().isEmpty && maximumAmount.trim().isEmpty) && networkProvider.isConnected){
                          //Navigate to Payment Screen
                          Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
                            Routes.swapPayment, (route) => route.isFirst, arguments: ExchangeDataWithRecipientAddress(_exchangeData.from, _exchangeData.to, _exchangeData.amountFrom, "", _recipientAddressController.text, _exchangeData.fromBlockChain, _exchangeData.toBlockChain, fromProtocol: _exchangeData.fromProtocol, toProtocol: _exchangeData.toProtocol, refundAddress: _showRefundAddress ? _refundWalletAddressController.text : '', exchangeName: _exchangeData.exchangeName, partner: _exchangeData.partner, fixed: _exchangeData.fixed, direction: _exchangeData.direction, rateId: _exchangeData.rateId, quick: _exchangeData.quick));
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isNextButtonEnabled(minimumAmount, maximumAmount, context, networkProvider)
                          ? Color(0xff0BA70F)
                          : settingsStore.isDarkTheme
                          ? Color(0xff32324A)
                          : Color(0xffFFFFFF),
                      padding:
                      EdgeInsetsDirectional.only(top: 10, bottom: 10, start: 50, end: 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(tr(context).restore_next,
                        style: TextStyle(
                            color: isNextButtonEnabled(minimumAmount, maximumAmount, context, networkProvider)
                                ? Color(0xffffffff)
                                : settingsStore.isDarkTheme
                                ? Color(0xff77778B)
                                : Color(0xffB1B1D1),
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Future<void> _presentQRScanner(BuildContext context,
      ValidateAddressProvider validateAddressProvider, String to) async {
    try {
      final code = await presentQRScanner(context);
      final uri = Uri.parse(code!);
      var address = '';

      address = uri.path;
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        validateAddressProvider.setRecipientAddress(address);
        _recipientAddressController.text =
            validateAddressProvider.getRecipientAddress();
        validateAddressProvider.validateAddressData(context, {
          "currency": to,
          "address": _recipientAddressController.text.toString(),
          "network": _exchangeData.toProtocol!,
          "extraId": _exchangeData.extraIdName!
        });
      });
    } catch (e) {
      print('Error $e');
    }
  }

  Future<void> _presentRefundQRScanner(BuildContext context,
      RefundValidateAddressProvider refundValidator, String from) async {
    try {
      final code = await presentQRScanner(context);
      final uri = Uri.parse(code!);
      final address = uri.path;
      WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
        refundValidator.setRecipientAddress(address);
        _refundWalletAddressController.text = address;
        refundValidator.validateAddressData(context, {
          "currency": from,
          "address": address,
          "network": _exchangeData.fromProtocol ?? "",
          "extraId": ""
        });
      });
    } catch (e) {
      print('Refund QR scan error: $e');
    }
  }

  @override
  void dispose() {
    _recipientAddressController.dispose();
    _destinationTagController.dispose();
    _refundWalletAddressController.dispose();
    _getExchangeAmountStreamController.close();
    timer.cancel();
    if(_isInitialized) {
      validateAddressProvider.dispose();
    }
    _focusWalletAddress.dispose();
    _focusDestinationTag.dispose();
    super.dispose();
  }
}
