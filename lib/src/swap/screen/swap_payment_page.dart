import 'package:beldex_wallet/src/swap/exchange/models/exchange_offer.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_exchange_service.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_models.dart';
import 'dart:async';

import 'package:beldex_wallet/l10n.dart';
import 'package:beldex_wallet/src/screens/base_page.dart';
import 'package:beldex_wallet/src/stores/settings/settings_store.dart';
import 'package:beldex_wallet/src/stores/wallet/wallet_store.dart';
import 'package:beldex_wallet/src/swap/api_client/get_exchange_amount_api_client.dart';
import 'package:beldex_wallet/src/swap/database/swap_transaction_history_model.dart';
import 'package:beldex_wallet/src/swap/exchange/exchange_manager.dart';
import 'package:beldex_wallet/src/swap/exchange/models/exchange_rate.dart';
import 'package:beldex_wallet/src/swap/exchange/models/order_request.dart';
import 'package:beldex_wallet/src/swap/model/create_transaction_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../../routes.dart';
import '../../util/network_provider.dart';
import '../../widgets/no_internet.dart';
import '../dialog/show_offer_changed_dialog.dart';
import '../dialog/show_swap_initiating_transaction_dialog.dart';
import '../util/circular_progress_bar.dart';
import '../util/data_class.dart';
import '../util/utils.dart';
import '../database/swap_txn_history.dart';
import 'number_stepper.dart';

class SwapPaymentPage extends BasePage {
  SwapPaymentPage({required this.exchangeDataWithRecipientAddress});

  final ExchangeDataWithRecipientAddress exchangeDataWithRecipientAddress;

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
    return SwapPaymentHome(exchangeDataWithRecipientAddress: exchangeDataWithRecipientAddress,);
  }
}

class SwapPaymentHome extends StatefulWidget {
  SwapPaymentHome({required this.exchangeDataWithRecipientAddress});

  final ExchangeDataWithRecipientAddress exchangeDataWithRecipientAddress;

  @override
  State<SwapPaymentHome> createState() => _SwapPaymentHomeState();
}

class _SwapPaymentHomeState extends State<SwapPaymentHome> {
  int currentStep = 3;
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

  late GetExchangeAmountApiClient getExchangeAmountApiClient;
  late StreamController<ExchangeRate>
      _getExchangeAmountStreamController;
  late Timer timer;
  late ExchangeDataWithRecipientAddress _exchangeDataWithRecipientAddress;
  ExchangeRate? _latestExchangeRate;
  String sendAmount = '';
  String from = '';
  String to = '';
  late FlutterSecureStorage secureStorage;
  late NetworkProvider networkProvider;

  @override
  void initState() {
    secureStorage = FlutterSecureStorage(aOptions: AndroidOptions(
      migrateOnAlgorithmChange: true,
      resetOnError: false,
    ),);
    _exchangeDataWithRecipientAddress = widget.exchangeDataWithRecipientAddress;
    sendAmount = _exchangeDataWithRecipientAddress.amountFrom ?? '';
    from = _exchangeDataWithRecipientAddress.from ?? '';
    to = _exchangeDataWithRecipientAddress.to ?? '';
    getExchangeAmountApiClient = GetExchangeAmountApiClient();
    // Create a stream controller and exchange amount to the stream.
    _getExchangeAmountStreamController =
        StreamController<ExchangeRate>();    Future.delayed(Duration(seconds: 2), () {
      callGetExchangeAmountApi(getExchangeAmountApiClient, sendAmount);
      if (!mounted) return;
      timer = Timer.periodic(Duration(seconds: 30), (timer) {
        if (!mounted && !networkProvider.isConnected) return;
        callGetExchangeAmountApi(getExchangeAmountApiClient, sendAmount);
      }); // Start adding getExchangeAmount api result to the stream.
    });
    super.initState();
  }

  void callGetExchangeAmountApi(
      GetExchangeAmountApiClient getExchangeAmountApiClient, String amountFrom) {
    getExchangeAmountApiClient.getExchangeAmountData(context,
        {'from': _exchangeDataWithRecipientAddress.from ?? '', 'fromNetwork': _exchangeDataWithRecipientAddress.fromProtocol ?? '', "to": _exchangeDataWithRecipientAddress.to ?? '', 'toNetwork': _exchangeDataWithRecipientAddress.toProtocol ?? '', "amountFrom": amountFrom,
          if (_exchangeDataWithRecipientAddress.partner != null) 'partner': _exchangeDataWithRecipientAddress.partner!,
          if (_exchangeDataWithRecipientAddress.fixed != null) 'fixed': '${_exchangeDataWithRecipientAddress.fixed}',
          'quick': '${_exchangeDataWithRecipientAddress.quick}'}).then((value) {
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

  bool isConfirmationButtonEnabled(String minimumAmount, String maximumAmount, BuildContext context, NetworkProvider networkProvider) {
    return (minimumAmount.trim().isEmpty && maximumAmount.trim().isEmpty) && networkProvider.isConnected;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final settingsStore = Provider.of<SettingsStore>(context);
    final scrollController = ScrollController(keepScrollOffset: true);
    final walletStore = Provider.of<WalletStore>(context);
    return Consumer<NetworkProvider>(
        builder: (context, networkProvider, child) {
          this.networkProvider = networkProvider;
        return StreamBuilder<ExchangeRate>(
          stream: _getExchangeAmountStreamController.stream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                  child: circularProgressBar(Color(0xff0BA70F), 4.0)); // Display a loading indicator when waiting for data.
            } else if (snapshot.hasError || !snapshot.hasData || !networkProvider.isConnected) {
              return noInternet(settingsStore, screenWidth, tr(context)); // Display an error message if an error occurs. or Display a message when no data is available.
            } else {
              return body(screenWidth, screenHeight, settingsStore,
                  scrollController, snapshot.data!, networkProvider, walletStore.subaddress.address);
            }
          },
        );
      }
    );
  }

  Widget body(
    double screenWidth,
    double screenHeight,
    SettingsStore settingsStore,
    ScrollController scrollController,
    ExchangeRate exchangeRateData, NetworkProvider networkProvider, String walletAddress,
  ) {
    //GetExchangeAmount
    var exchangeRate = "---";
    var serviceFee = "---";
    var networkFee = "---";
    var getAmount = "---";
    var minimumAmount = "";
    var maximumAmount = "";
    _latestExchangeRate = exchangeRateData;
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        //Payment->Checkout Screen
                        paymentCheckoutScreen(
                            settingsStore,
                            exchangeRate,
                            serviceFee,
                            networkFee,
                            getAmount,
                            minimumAmount, maximumAmount, networkProvider, walletAddress),
                        //Payment->Send funds to the address below Screen
                      ],
                    ),
                  ),
                ),
              ),
            ));
          }),
        ),
      ],
    );
  }

  Widget paymentCheckoutScreen(
      SettingsStore settingsStore,
      String exchangeRate,
      String serviceFee,
      String networkFee,
      String getAmount, String minimumAmount, String maximumAmount, NetworkProvider networkProvider, String walletAddress) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        pairsWidget(settingsStore: settingsStore, from: from, to: to),
        //Checkout Title
        Text(
          tr(context).swap_checkout,
          style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: settingsStore.isDarkTheme
                  ? Color(0xffFFFFFF)
                  : Color(0xff060606)),
        ),
        //You Send Details
        Container(
            margin: EdgeInsetsDirectional.only(top: 20, bottom: 10),
            padding: EdgeInsetsDirectional.all(10),
            decoration: BoxDecoration(
              color: settingsStore.isDarkTheme
                  ? Colors.transparent
                  : Color(0xffFFFFFF),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: settingsStore.isDarkTheme
                    ? Color(0xff484856)
                    : Color(0xffDADADA),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(context).youSend,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: settingsStore.isDarkTheme
                                ? Color(0xffFFFFFF)
                                : Color(0xff222222)),
                      ),
                      Text(
                        '$sendAmount ${from.toUpperCase()}',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xff20D030)),
                      ),
                    ],
                  ),
                ),
                networkWidget(context, settingsStore, _exchangeDataWithRecipientAddress.fromProtocol)
              ],
            )),
        Visibility(
          visible: minimumAmount.trim().isNotEmpty || maximumAmount.trim().isNotEmpty,
          child: Container(
            margin: EdgeInsetsDirectional.only(bottom: 10.0),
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
                            text: minimumAmount.trim().isNotEmpty ?'$minimumAmount $from':maximumAmount.trim().isNotEmpty ?'$maximumAmount $from':'',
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
        //You Get Details
        Container(
            margin: EdgeInsetsDirectional.only(bottom: 10),
            padding: EdgeInsetsDirectional.all(10),
            decoration: BoxDecoration(
              color: settingsStore.isDarkTheme
                  ? Colors.transparent
                  : Color(0xffFFFFFF),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: settingsStore.isDarkTheme
                    ? Color(0xff484856)
                    : Color(0xffDADADA),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(context).youGet,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: settingsStore.isDarkTheme
                                ? Color(0xffFFFFFF)
                                : Color(0xff222222)),
                      ),
                      Text(
                        '${double.tryParse(getAmount) == 0.0 ? "..." : getAmount} ${to.toUpperCase()}',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xff20D030)),
                      ),
                    ],
                  ),
                ),
                networkWidget(context, settingsStore, _exchangeDataWithRecipientAddress.toProtocol)
              ],
            )),
        //Exchange Fee 0.25 % Details
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 10,
            ),
            Text(
              tr(context).service_fee,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: settingsStore.isDarkTheme
                      ? Color(0xffFFFFFF)
                      : Color(0xff222222)),
            ),
            SizedBox(
              height: 5,
            ),
            Text(
              '$serviceFee ${to.toUpperCase()}',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: settingsStore.isDarkTheme
                      ? Color(0xffFFFFFF)
                      : Color(0xff222222)),
            ),
            Container(
              margin: EdgeInsetsDirectional.only(top: 10.0),
              height: 1,
              color: settingsStore.isDarkTheme
                  ? Color(0xff4F4F70)
                  : Color(0xffDADADA),
            )
          ],
        ),
        //Network Fee Details
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 10,
            ),
            Text(
              tr(context).network_fee,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: settingsStore.isDarkTheme
                      ? Color(0xffFFFFFF)
                      : Color(0xff222222)),
            ),
            SizedBox(
              height: 5,
            ),
            Text(
              '$networkFee ${to.toUpperCase()}',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: settingsStore.isDarkTheme
                      ? Color(0xffFFFFFF)
                      : Color(0xff222222)),
            ),
            Container(
              margin: EdgeInsetsDirectional.only(top: 10.0),
              height: 1,
              color: settingsStore.isDarkTheme
                  ? Color(0xff4F4F70)
                  : Color(0xffDADADA),
            )
          ],
        ),
        //Recipient Address Details
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 10,
            ),
            Text(
              tr(context).transaction_details_recipient_address,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: settingsStore.isDarkTheme
                      ? Color(0xffFFFFFF)
                      : Color(0xff222222)),
            ),
            SizedBox(
              height: 5,
            ),
            Text(
              _exchangeDataWithRecipientAddress.recipientAddress!,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: settingsStore.isDarkTheme
                      ? Color(0xffFFFFFF)
                      : Color(0xff222222)),
            ),
            Container(
              margin: EdgeInsetsDirectional.only(top: 10.0),
              height: 1,
              color: settingsStore.isDarkTheme
                  ? Color(0xff4F4F70)
                  : Color(0xffDADADA),
            )
          ],
        ),
        //Refund Address Details
        Visibility(
          visible: _exchangeDataWithRecipientAddress.refundAddress != null && _exchangeDataWithRecipientAddress.refundAddress!.isNotEmpty,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 10,
              ),
              Text(
                tr(context).swap_refund_address,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: settingsStore.isDarkTheme
                        ? Color(0xffFFFFFF)
                        : Color(0xff222222)),
              ),
              SizedBox(
                height: 5,
              ),
              Text(
                _exchangeDataWithRecipientAddress.refundAddress ?? '',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: settingsStore.isDarkTheme
                        ? Color(0xffFFFFFF)
                        : Color(0xff222222)),
              ),
              Container(
                margin: EdgeInsetsDirectional.only(top: 10.0),
                height: 1,
                color: settingsStore.isDarkTheme
                    ? Color(0xff4F4F70)
                    : Color(0xffDADADA),
              )
            ],
          ),
        ),
        //Exchange Rate Details
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 10,
            ),
            Text(
              tr(context).exchangeRate,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: settingsStore.isDarkTheme
                      ? Color(0xffFFFFFF)
                      : Color(0xff222222)),
            ),
            SizedBox(
              height: 5,
            ),
            Text(
              '1 ${from.toUpperCase()} ~ $exchangeRate ${to.toUpperCase()}',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: settingsStore.isDarkTheme
                      ? Color(0xffFFFFFF)
                      : Color(0xff222222)),
            ),
            Container(
              margin: EdgeInsetsDirectional.only(top: 10.0, bottom: 30),
              height: 1,
              color: settingsStore.isDarkTheme
                  ? Color(0xff4F4F70)
                  : Color(0xffDADADA),
            )
          ],
        ),
        //Estimated Time
        Visibility(
          visible: false,
          child: Container(
            margin: EdgeInsetsDirectional.only(top: 10, bottom: 30),
            padding: EdgeInsetsDirectional.all(10),
            decoration: BoxDecoration(
                color: settingsStore.isDarkTheme
                    ? Colors.transparent
                    : Color(0xffFFFFFF),
                border: Border.all(
                  color: settingsStore.isDarkTheme
                      ? Color(0xff4F4F70)
                      : Color(0xffDADADA),
                ),
                borderRadius: BorderRadius.all(Radius.circular(8))),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 12,
                  color: settingsStore.isDarkTheme
                      ? Color(0xffAFAFBE)
                      : Color(0xff737373),
                ),
                SizedBox(
                  width: 5,
                ),
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                      text: '${tr(context).swap_estimated_time} ',
                      style: TextStyle(
                          color: settingsStore.isDarkTheme
                              ? Color(0xffAFAFBE)
                              : Color(0xff737373),
                          fontSize: 12,
                          fontWeight: FontWeight.w400),
                      children: [
                        TextSpan(
                            text: tr(context).swap_estimated_time_value,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: settingsStore.isDarkTheme
                                    ? Color(0xffFFFFFF)
                                    : Color(0xff222222)))
                      ]),
                ),
              ],
            ),
          ),
        ),
        //Confirm and Make Payment Button
        Align(
          alignment: Alignment.center,
          child: ElevatedButton(
            onPressed: () {
              if(isConfirmationButtonEnabled(minimumAmount, maximumAmount, context, networkProvider)) {
                showSwapInitiatingTransactionDialog(context, settingsStore);
                final refundAddress = _exchangeDataWithRecipientAddress.refundAddress;
                if (_exchangeDataWithRecipientAddress.extraIdName!.isNotEmpty) {
                  final params = <String, String>{
                    "from": from,
                    "to": to,
                    "address": _exchangeDataWithRecipientAddress.recipientAddress!,
                    "extraId": _exchangeDataWithRecipientAddress.extraIdName!,
                    "amountFrom": sendAmount
                  };
                  if (refundAddress != null && refundAddress.isNotEmpty) {
                    params["refundAddress"] = refundAddress;
                  }
                  createTransaction(params, _exchangeDataWithRecipientAddress.toBlockChain!, walletAddress, false);
                } else {
                  final params = <String, String>{
                    "from": from,
                    "to": to,
                    "address": _exchangeDataWithRecipientAddress.recipientAddress!,
                    "amountFrom": sendAmount
                  };
                  if (refundAddress != null && refundAddress.isNotEmpty) {
                    params["refundAddress"] = refundAddress;
                  }
                  createTransaction(params, _exchangeDataWithRecipientAddress.toBlockChain!, walletAddress, false);
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isConfirmationButtonEnabled(minimumAmount, maximumAmount, context, networkProvider)
                  ? Color(0xff0BA70F)
                  : settingsStore.isDarkTheme
                  ? Color(0xff32324A)
                  : Color(0xffFFFFFF),
              padding:
                  EdgeInsetsDirectional.only(top: 10, bottom: 10, start: 25, end: 25),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(tr(context).swap_confirm_and_make_payment,
                style: TextStyle(
                    color: isConfirmationButtonEnabled(minimumAmount, maximumAmount, context, networkProvider)
                        ? Color(0xffffffff)
                        : settingsStore.isDarkTheme
                        ? Color(0xff77778B)
                        : Color(0xffB1B1D1),
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ),
        )
      ],
    );
  }

  /// Re-quotes the picked SwapSpace offer. Returns false, after telling the
  /// user, when it is gone or pays clearly less than what is on screen.
  Future<bool> _confirmSwapspaceQuote(Map<String, String> params) async {
    final service = ExchangeManager.selectedService;
    if (service is! SwapspaceExchangeService) return true;
    final data = _exchangeDataWithRecipientAddress;
    final fixed = data.fixed ?? false;
    final List<ExchangeOffer> offers;
    try {
      final amount = params['amountFrom'] ?? data.amountFrom ?? '0';
      offers = data.quick
          ? await service.getBestQuotes(
              fromCurrency: data.from ?? '',
              fromNetwork: data.fromProtocol ?? '',
              toCurrency: data.to ?? '',
              toNetwork: data.toProtocol ?? '',
              amount: amount,
              fixed: fixed,
              forceRefresh: true,
            )
          : await service.getOffers(
              fromCurrency: data.from ?? '',
              fromNetwork: data.fromProtocol ?? '',
              toCurrency: data.to ?? '',
              toNetwork: data.toProtocol ?? '',
              amount: amount,
              forceRefresh: true,
            );
    } catch (error) {
      if (!mounted) return false;
      Navigator.of(context).pop();
      Fluttertoast.showToast(msg: '$error', toastLength: Toast.LENGTH_LONG);
      return false;
    }
    if (!mounted) return false;

    // Quick exchange follows the best offer; otherwise the picked partner.
    final leader = data.quick ? bestOffer(offers, fixed: fixed) : null;
    final same = data.partner == null
        ? null
        : data.quick
        ? (leader?.partner == data.partner ? leader : null)
        : findOffer(offers, partner: data.partner!, fixed: fixed);
    final shown = double.tryParse(_latestExchangeRate?.amountTo ?? '') ?? 0;
    if (same != null && !quoteNeedsConfirmation(shownAmount: shown, offer: same)) {
      return true;
    }

    Navigator.of(context).pop(); // the "initiating" dialog
    final next = same ?? bestOffer(offers, fixed: fixed) ?? bestOffer(offers);
    final accepted = await showOfferChangedDialog(
      context,
      body: next == null
          ? tr(context).swap_no_offers
          : tr(context).swap_offer_changed_body(
              next.partner,
              '${toStringAsFixed('${next.toAmount}')} ${to.toUpperCase()}',
            ),
      canAccept: next != null,
    );
    if (accepted == true && next != null && mounted) {
      // The new partner may insist on a refund address that was not entered.
      try {
        final partner = await service.getPartner(next.partner);
        if (!mounted) return false;
        if ((partner?.requiresRefund(fixed: next.fixed) ?? false) &&
            (data.refundAddress ?? '').isEmpty) {
          Fluttertoast.showToast(
            msg: tr(context).swap_refund_required(next.partner),
            toastLength: Toast.LENGTH_LONG,
          );
          return false;
        }
      } catch (error) {
        print('refund requirement lookup failed: $error');
      }
      if (!mounted) return false;
      setState(() {
        data.partner = next.partner;
        data.fixed = next.fixed;
        data.direction = next.direction;
      });
      callGetExchangeAmountApi(getExchangeAmountApiClient, params['amountFrom'] ?? sendAmount);
    }
    return false;
  }

  void createTransaction(Map<String, String> params, String? toBlockChain, String walletAddress, bool isPrivacySwap) async {
    if (!await _confirmSwapspaceQuote(params)) return;
    callCreateTransactionApi(params).then((value) {
      if (value?.result != null) {
        print('Status -> Success');
        if(value?.orderInfo != null) {
          final exchangeName = _exchangeDataWithRecipientAddress.exchangeName ??
              ExchangeManager.selectedType?.name ?? 'changelly';
          // Some exchanges answer without the refund address, so keep the one
          // the user entered. Nothing is stored when both are empty.
          final answered = value!.orderInfo!.refundAddress?.trim() ?? '';
          final entered =
              _exchangeDataWithRecipientAddress.refundAddress?.trim() ?? '';
          final refundAddress = answered.isNotEmpty
              ? answered
              : (entered.isNotEmpty ? entered : null);
          final details = <String, dynamic>{
            ...value!.orderInfo!.toJson(),
            'blockchainFrom': _exchangeDataWithRecipientAddress.fromBlockChain,
            'blockchainTo': _exchangeDataWithRecipientAddress.toBlockChain,
            'networkFrom': _exchangeDataWithRecipientAddress.fromProtocol,
            'networkTo': _exchangeDataWithRecipientAddress.toProtocol,
            'partner': _exchangeDataWithRecipientAddress.partner,
            'refundAddress': refundAddress,
          };
          SwapTxnHistory.instance.updateTransactionDetails(
            value.orderInfo!.orderId,
            walletAddress,
            exchangeType: exchangeName,
            details: details,
          );
          final swapType = isPrivacySwap ? 'privacy' : 'normal';
          final swapTransactionHistoryModel = SwapTransactionHistoryModel(
              uuid: "0",
              walletAddress: walletAddress,
              exchange: exchangeName,
              txnId: value.orderInfo!.orderId,
              txnStatus: value.orderInfo!.status ?? "waiting",
              txnType: value.orderInfo!.type,
              swapType: swapType,
              currencyFrom: value.orderInfo!.currencyFrom ?? '',
              networkFrom: _exchangeDataWithRecipientAddress.fromProtocol,
              blockchainFrom: _exchangeDataWithRecipientAddress.fromBlockChain,
              currencyTo: value.orderInfo!.currencyTo ?? '',
              networkTo: _exchangeDataWithRecipientAddress.toProtocol,
              blockchainTo: _exchangeDataWithRecipientAddress.toBlockChain,
              payinAddress: value.orderInfo!.payinAddress,
              payinAddressMemo: value.orderInfo!.payinExtraId,
              payoutAddress: value.orderInfo!.payoutAddress,
              payoutAddressMemo: value.orderInfo!.payoutExtraId,
              refundAddress: refundAddress,
              refundStatus : 'not_returned',
              refundAddressMemo: value.orderInfo!.refundExtraId,
              amountFrom: value.orderInfo!.amountExpectedFrom,
              amountTo: value.orderInfo!.amountExpectedTo ?? value.orderInfo!.amountTo,
              networkFee: value.orderInfo!.networkFee,
              platformFee: value.orderInfo!.platformFee,
              partner: _exchangeDataWithRecipientAddress.partner,
              // SwapSpace keeps the API answer, which holds the expiry time.
              rawResponse: exchangeName == 'swapspace'
                  ? value.orderInfo!.rawResponse
                  : value.result,
              createdAt: toMsEpoch(value.orderInfo!.createdAt),
              updatedAt: toMsEpoch(value.orderInfo!.createdAt),
          );
          Future.delayed(Duration(seconds: 2), () {
            Navigator.of(context).pushNamedAndRemoveUntil(
                Routes.swapPaymentDetails, (route) => route.isFirst,
                arguments: TransactionDetails(swapTransactionHistoryModel, walletAddress, exchangeName: exchangeName)); // Start adding getExchangeAmount api result to the stream.
          });
        }
      } else if (value?.error != null) {
        print('Status -> error ${value!.error!.message}');
        Navigator.of(context).pop();
        var errorMessage = value.error?.message ?? "";
        if(errorMessage.isNotEmpty) {
          if(errorMessage.contains("Order creation failed")){
            errorMessage = tr(context).order_creation_failed_error_message;
          }
          Fluttertoast.showToast(
            msg: errorMessage,
            toastLength: Toast.LENGTH_LONG,
            gravity: ToastGravity.BOTTOM,
            textColor: Colors.white,
            backgroundColor: Color(0xff0ba70f),
          );
        }
      } else {
        Navigator.of(context).pop();
      }
    });
  }

  Future<CreateTransactionModel?> callCreateTransactionApi(params) async {
    try {
      final service = ExchangeManager.selectedService;
      if (service == null) return null;
      final request = OrderRequest(
        fromCurrency: _exchangeDataWithRecipientAddress.from ?? '',
        fromNetwork: _exchangeDataWithRecipientAddress.fromProtocol ?? '',
        toCurrency: _exchangeDataWithRecipientAddress.to ?? '',
        toNetwork: _exchangeDataWithRecipientAddress.toProtocol ?? '',
        destinationAddress: _exchangeDataWithRecipientAddress.recipientAddress ?? '',
        destinationAddressMemo: _exchangeDataWithRecipientAddress.extraIdName,
        depositAmount: (params['amountFrom'] ?? _exchangeDataWithRecipientAddress.amountFrom ?? '0'),
        refundAddress: _exchangeDataWithRecipientAddress.refundAddress,
        rate: _latestExchangeRate?.rate,
        networkFee: _latestExchangeRate?.networkFee,
        partner: _exchangeDataWithRecipientAddress.partner,
        fixed: _exchangeDataWithRecipientAddress.fixed,
        direction: _exchangeDataWithRecipientAddress.direction,
        rateId: _exchangeDataWithRecipientAddress.rateId,
        quick: _exchangeDataWithRecipientAddress.quick,
      );
      final order = await service.createOrder(request);
      return orderInfoToCreateTransactionModel(order);
    } catch (error) {
      print('create transaction api error: $error');
      return CreateTransactionModel(error: Error(message: '$error'));
    }
  }

  @override
  void dispose() {
    timer.cancel();
    _getExchangeAmountStreamController.close();
    super.dispose();
  }
}
