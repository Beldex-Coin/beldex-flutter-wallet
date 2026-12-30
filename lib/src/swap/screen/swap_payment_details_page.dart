import 'dart:async';

import 'package:beldex_wallet/l10n.dart';
import 'package:beldex_wallet/src/screens/base_page.dart';
import 'package:beldex_wallet/src/stores/settings/settings_store.dart';
import 'package:beldex_wallet/src/swap/exchange/exchange_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../../routes.dart';
import '../../stores/sync/sync_store.dart';
import '../../util/clipboard_helper.dart';
import '../../util/network_provider.dart';
import '../../widgets/no_internet.dart';
import '../database/swap_transaction_history_model.dart';
import '../dialog/show_qr_code_dialog.dart';
import '../exchange/models/order_info.dart';
import '../model/get_transactions_model.dart';
import '../provider/get_transactions_provider.dart';
import '../util/circular_progress_bar.dart';
import '../util/data_class.dart';
import '../util/utils.dart';
import '../database/swap_txn_history.dart';
import 'number_stepper.dart';

class SwapPaymentDetailsPage extends BasePage {
  SwapPaymentDetailsPage({required this.transactionDetails});

  final TransactionDetails transactionDetails;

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
    return SwapPaymentDetailsHome(transactionDetails: transactionDetails);
  }
}

class SwapPaymentDetailsHome extends StatefulWidget {
  SwapPaymentDetailsHome({required this.transactionDetails});

  final TransactionDetails transactionDetails;

  @override
  State<SwapPaymentDetailsHome> createState() => _SwapPaymentDetailsHomeState();
}

class _SwapPaymentDetailsHomeState extends State<SwapPaymentDetailsHome> {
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

  late SwapTransactionHistoryModel createdTransactionDetails;
  String _walletAddress = "";
  late Timer timer;
  late StreamController<GetTransactionsModel> _getStatusStreamController;
  bool _isVisibleQRCodeDialog = false;

  ValueNotifier<String> pendingTransactionTimeRemaining = ValueNotifier("");
  Timer? pendingTransactionTimer;
  bool timeIsExpire = false;
  String status = "overdue";
  //var createdTxnDetails = {'type': 'float', 'payTill': DateTime.now().toString()};
  late GetTransactionsProvider getTransactionsProvider;
  bool _isInitialized = false;
  bool _errorShown = false;
  late NetworkProvider networkProvider;

  void startAndStopPendingTransactionTimer(SwapTransactionHistoryModel createdTransactionDetails) {
    pendingTransactionTimer?.cancel();
    final start = DateTime.fromMillisecondsSinceEpoch(createdTransactionDetails.createdAt);
    final newTime = swapExpiry(createdTransactionDetails) ??
        start.add(Duration(hours: 3));
    final countDownDate = newTime.millisecondsSinceEpoch;

    pendingTransactionTimer = Timer.periodic(Duration(seconds: 1), (Timer t) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final distance = countDownDate - now;

      final hours = (distance ~/ (1000 * 60 * 60)) % 24;
      final minutes = (distance ~/ (1000 * 60)) % 60;
      final seconds = (distance ~/ 1000) % 60;

      pendingTransactionTimeRemaining.value = '$hours h $minutes m $seconds s';

      if (distance < 0) {
        if (_walletAddress.isNotEmpty) {
          final OrderInfo orderInfo = OrderInfo(
            orderId: createdTransactionDetails.txnId,
            type: 'float',
            networkFee: createdTransactionDetails.networkFee,
            platformFee: createdTransactionDetails.platformFee,
            apiExtraFee: createdTransactionDetails.networkFee,
            payinAddress: createdTransactionDetails.payinAddress,
            payinExtraId: createdTransactionDetails.payinAddressMemo,
            payoutAddress: createdTransactionDetails.payoutAddress,
            payoutExtraId: createdTransactionDetails.payoutAddressMemo,
            refundAddress: createdTransactionDetails.refundAddress,
            refundExtraId: createdTransactionDetails.refundAddressMemo,
            amountExpectedFrom: createdTransactionDetails.amountFrom,
            amountExpectedTo: createdTransactionDetails.amountTo,
            amountTo: createdTransactionDetails.amountTo,
            status: status,
            currencyFrom: createdTransactionDetails.currencyFrom,
            currencyTo: createdTransactionDetails.currencyTo,
            payTill: DateTime.now().add(const Duration(minutes: 15)).toUtc().toIso8601String(),
            createdAt: toMsEpoch(createdTransactionDetails.createdAt),
            payinConfirmations: 0,
            rawResponse: createdTransactionDetails.rawResponse,
          );
          final details = <String, dynamic>{
            ...orderInfo.toJson(),
            'blockchainFrom': createdTransactionDetails.blockchainFrom,
            'blockchainTo': createdTransactionDetails.blockchainTo,
            'networkFrom': createdTransactionDetails.networkFrom,
            'networkTo': createdTransactionDetails.networkTo,
          };
          SwapTxnHistory.instance.updateTransactionDetails(
            createdTransactionDetails.txnId,
            createdTransactionDetails.walletAddress,
            exchangeType: createdTransactionDetails.exchange,
            details: details,
          );
        }
        pendingTransactionTimeRemaining.value = '00:00:00';
        timeIsExpire = true;
        clearIntervals();
        Future.delayed(Duration(seconds: 2), () {
          callUnPaidScreen(createdTransactionDetails, status);
        });
      }
    });
  }

  void clearIntervals() {
    pendingTransactionTimer?.cancel();
  }

  void callUnPaidScreen(SwapTransactionHistoryModel createdTransactionDetails, String? status) {
    Navigator.of(context).pushNamedAndRemoveUntil(
        Routes.swapUnPaid, (route) => route.isFirst,
        arguments: TransactionStatus(createdTransactionDetails, status, _walletAddress, exchangeName: widget.transactionDetails.exchangeName ?? ExchangeManager.selectedType?.name ?? 'changelly'));
  }

  @override
  void initState() {
    createdTransactionDetails = widget.transactionDetails.createTransactionModel;
    startAndStopPendingTransactionTimer(createdTransactionDetails);
    _walletAddress = widget.transactionDetails.walletAddress;
    _getStatusStreamController = StreamController<GetTransactionsModel>();
    getTransactionsProvider = Provider.of<GetTransactionsProvider>(context, listen: false);
    getTransactionsProvider.addListener(_onStatusUpdate);
    Future.delayed(Duration(seconds: 2), () {
      _pollStatus();
      if (!mounted) return;
      timer = Timer.periodic(Duration(seconds: 30), (timer) {
        if (!mounted && !networkProvider.isConnected) return;
        _pollStatus();
      });
    });
    super.initState();
  }

  void _pollStatus() {
    final exchangeName = widget.transactionDetails.exchangeName ?? ExchangeManager.selectedType?.name ?? 'changelly';
    getTransactionsProvider.getTransactionsData(context, {"id": createdTransactionDetails.txnId, "destinationAddress": "${createdTransactionDetails.payoutAddress}"}, exchangeName: exchangeName);
  }

  void _onStatusUpdate() {
    final value = getTransactionsProvider.data;
    if (value == null || value.result == null || value.result!.isEmpty) return;
    final transactionDetails = value.result!.first;
    final orderInfo = value.orderInfo;
    status = transactionDetails.status ?? '';
    if (_walletAddress.isNotEmpty && status != "waiting") {
      final details = <String, dynamic>{
        ...orderInfo!.toJson(),
        'blockchainFrom': null,
        'blockchainTo': null,
        'networkFrom': null,
        'networkTo': null,
      };
      SwapTxnHistory.instance.updateTransactionDetails(
        orderInfo.orderId,
        _walletAddress,
        exchangeType: widget.transactionDetails.exchangeName ?? ExchangeManager.selectedType?.name ?? 'changelly',
        details: details,
      );
    }
    if (!_getStatusStreamController.isClosed) {
      _getStatusStreamController.sink.add(value);
    }
    switch(status){
      case "waiting" :{
        //Swap Payment Details Screen
        break;
      }
      case "confirming" :
      case "verifying" :
      case "exchanging" :
      case "sending" :{
        //Exchanging Screen
        if(_isVisibleQRCodeDialog) {
          Navigator.of(context).pop(true);
        }
        Future.delayed(Duration(seconds: 2), () {
          Navigator.of(context).pushNamedAndRemoveUntil(
              Routes.swapExchanging, (route) => route.isFirst,
              arguments: TransactionDataWithWalletAddress(createdTransactionDetails, _walletAddress, exchangeName: widget.transactionDetails.exchangeName));
        });
        break;
      }
      case "finished" : {
        //Completed Screen
        if(_isVisibleQRCodeDialog) {
          Navigator.of(context).pop(true);
        }
        Future.delayed(Duration(seconds: 2), () {
          Navigator.of(context).pushNamedAndRemoveUntil(
              Routes.swapCompleted, (route) => route.isFirst,
              arguments: TransactionStatus(createdTransactionDetails, status, _walletAddress, exchangeName: widget.transactionDetails.exchangeName));
        });
        break;
      }
      case "refunded" :
      case "failed" :
      case "overdue" :
      case "expired" : {
        //Failed, Overdue and Expired Screen
        if(_isVisibleQRCodeDialog) {
          Navigator.of(context).pop(true);
        }
        Future.delayed(Duration(seconds: 2), () {
          Navigator.of(context).pop(true);
          callUnPaidScreen(createdTransactionDetails, status);
        });
        break;
      }
      default: {
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final syncStore = Provider.of<SyncStore>(context);
    final settingsStore = Provider.of<SettingsStore>(context);
    final scrollController = ScrollController(keepScrollOffset: true);
    return Consumer<NetworkProvider>(
        builder: (context, networkProvider, child) {
          this.networkProvider = networkProvider;
        return StreamBuilder<GetTransactionsModel>(
          stream: _getStatusStreamController.stream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(child: circularProgressBar(Color(0xff0BA70F), 4.0)); // Display a loading indicator when waiting for data.
            } else if (snapshot.hasError || !snapshot.hasData || !networkProvider.isConnected) {
              return noInternet(settingsStore, screenWidth, tr(context)); // Display an error message if an error occurs. or Display a message when no data is available.
            } else {
              return body(
                  screenWidth,
                  screenHeight,
                  settingsStore,
                  scrollController,
                  createdTransactionDetails,
                  syncStore,networkProvider);
            }
          },
        );
      }
    );
  }

  Widget body(double screenWidth, double screenHeight, SettingsStore settingsStore, ScrollController scrollController, SwapTransactionHistoryModel createdTransactionDetails, SyncStore syncStore, NetworkProvider networkProvider){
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
        Flexible(
          flex:1,
          child: LayoutBuilder(builder:
              (BuildContext context, BoxConstraints constraints) {
            return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints:
                  BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Card(
                      margin: EdgeInsetsDirectional.only(
                          top: 15, start: 10, end: 10, bottom: 15),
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
                        child: paymentSendFundsToTheAddressBelowScreen(settingsStore,createdTransactionDetails, syncStore, networkProvider),
                      ),
                    ),
                  ),
                ));
          }),
        ),
      ],
    );
  }

  Widget paymentSendFundsToTheAddressBelowScreen(SettingsStore settingsStore, SwapTransactionHistoryModel createdTransactionDetails, SyncStore syncStore, NetworkProvider networkProvider,) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        pairsWidget(settingsStore: settingsStore, from: createdTransactionDetails.currencyFrom, to: createdTransactionDetails.currencyTo),
        //Send funds to the address below Title
        Text(
          tr(context).swap_send_funds_to_address_below,
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: settingsStore.isDarkTheme
                  ? Color(0xffFFFFFF)
                  : Color(0xff060606)),
        ),
        //Amount Details
        Container(
            margin: EdgeInsetsDirectional.only(top: 20, bottom: 20),
            padding: EdgeInsetsDirectional.only(start: 10),
            decoration: BoxDecoration(
              color: Colors.transparent,
              border: Border(
                  left: BorderSide(
                    width: 1.0,
                    color: settingsStore.isDarkTheme
                        ? Color(0xff303041)
                        : Color(0xffDADADA),
                  )),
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
                        tr(context).transaction_details_amount,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            color: settingsStore.isDarkTheme
                                ? Color(0xffAFAFBE)
                                : Color(0xff222222)),
                      ),
                      Text(
                        '${toStringAsFixed(createdTransactionDetails.amountFrom)} ${createdTransactionDetails.currencyFrom.toUpperCase()}',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xff20D030)),
                      ),
                    ],
                  ),
                ),
                Visibility(
                  visible: createdTransactionDetails.currencyFrom == "bdx",
                  child: Flexible(
                    flex: 1,
                    child: Observer(
                      builder: (_) {
                        return InkWell(
                        onTap: syncStatus(syncStore.status) && networkProvider.isConnected
                            ? () async {
                          await Navigator.pushNamed(context, Routes.send,
                              arguments: {'flash': true, 'address': createdTransactionDetails.payinAddress, 'amount': createdTransactionDetails.amountFrom});
                        } : null ,
                        child: Container(
                          padding: EdgeInsetsDirectional.only(
                              top: 5.0, bottom: 5.0, start: 10.0, end: 10.0),
                          decoration: BoxDecoration(
                              color: settingsStore.isDarkTheme
                                  ? Colors.transparent
                                  : Color(0xffFFFFFF),
                              border: Border.all(
                                color: Color(0xff20D030),
                              ),
                              borderRadius: BorderRadius.all(Radius.circular(8))),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              settingsStore.isDarkTheme
                                  ? SvgPicture.asset(
                                'assets/images/swap/swap_wallet_dark.svg',
                                width: 25,
                                height: 25,
                              )
                                  : SvgPicture.asset(
                                'assets/images/swap/swap_wallet_light.svg',
                                width: 25,
                                height: 25,
                              ),
                              SizedBox(
                                width: 5,
                              ),
                              Text('Wallet',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.normal,
                                      color: settingsStore.isDarkTheme
                                          ? Color(0xffFFFFFF)
                                          : Color(0xff222222)))
                            ],
                          ),
                        ),
                      );
                      }
                    ),
                  ),
                ),
              ],
            )),
        //Transaction ID with Time Details
        Container(
            width: MediaQuery.sizeOf(context).width,
            padding: EdgeInsetsDirectional.all(10),
            decoration: BoxDecoration(
              color: settingsStore.isDarkTheme
                  ? Colors.transparent
                  : Color(0xffFFFFFF),
              borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(5), topRight: Radius.circular(5)),
              border: Border.all(
                color: settingsStore.isDarkTheme
                    ? Color(0xff484856)
                    : Color(0xffDADADA),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(context).transaction_details_transaction_id,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffAFAFBE)
                          : Color(0xff737373)),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Expanded(
                      child: Text(
                        createdTransactionDetails.txnId,
                        maxLines: 2,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: settingsStore.isDarkTheme
                                ? Color(0xffEBEBEB)
                                : Color(0xff222222)),
                      ),
                    ),
                    SizedBox(
                      width: 5,
                    ),
                    InkWell(
                      onTap: () async {
                        await ClipboardHelper.copyWithAutoClear(createdTransactionDetails.txnId.toString());
                        await Fluttertoast.showToast(
                          msg: tr(context).copied,
                          toastLength: Toast.LENGTH_SHORT, // Toast duration (short or long)
                          gravity: ToastGravity.BOTTOM,
                          textColor: settingsStore.isDarkTheme ? Colors.black : Colors.white,// Toast gravity (top, center, or bottom)// Text color
                          backgroundColor: settingsStore.isDarkTheme ? Colors.grey.shade50 :Colors.grey.shade900,
                        );
                      },
                      child: Icon(
                        Icons.copy,
                        color: Color(0xff20D030),
                        size: 14,
                      ),
                    )
                  ],
                )
              ],
            )),
        Container(
            width: MediaQuery.sizeOf(context).width,
            margin: EdgeInsetsDirectional.only(bottom: 10),
            padding: EdgeInsetsDirectional.all(10),
            decoration: BoxDecoration(
              color: settingsStore.isDarkTheme
                  ? Colors.transparent
                  : Color(0xffFFFFFF),
              borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(5),
                  bottomRight: Radius.circular(5)),
              border: Border.all(
                color: settingsStore.isDarkTheme
                    ? Color(0xff484856)
                    : Color(0xffDADADA),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(context).swap_time_left_to_send(
                    toStringAsFixed(createdTransactionDetails.amountFrom),
                    createdTransactionDetails.currencyFrom.toUpperCase(),
                  ),
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffAFAFBE)
                          : Color(0xff737373)),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffAFAFBE)
                          : Color(0xff737373),
                      size: 15,
                    ),
                    SizedBox(
                      width: 5,
                    ),
                    ValueListenableBuilder<String>(
                      valueListenable: pendingTransactionTimeRemaining,
                      builder: (context, value, child) => Text(
                        value,//'${createdTransactionDetails?.createdAt}',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: settingsStore.isDarkTheme
                                ? Color(0xffEBEBEB)
                                : Color(0xff222222)),
                      ),
                    ),
                  ],
                )
              ],
            )),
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
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: settingsStore.isDarkTheme
                      ? Color(0xffAFAFBE)
                      : Color(0xff737373)),
            ),
            SizedBox(
              height: 5,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  flex: 2,
                  child: Text(
                    '${createdTransactionDetails.payinAddress}',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: settingsStore.isDarkTheme
                            ? Color(0xffFFFFFF)
                            : Color(0xff222222)),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  mainAxisSize: MainAxisSize.max,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    InkWell(
                        onTap: () async {
                          await ClipboardHelper.copyWithAutoClear(createdTransactionDetails.payinAddress.toString());
                          await Fluttertoast.showToast(
                            msg: tr(context).copied,
                            toastLength: Toast.LENGTH_SHORT, // Toast duration (short or long)
                            gravity: ToastGravity.BOTTOM,
                            textColor: settingsStore.isDarkTheme ? Colors.black : Colors.white,// Toast gravity (top, center, or bottom)// Text color
                            backgroundColor: settingsStore.isDarkTheme ? Colors.grey.shade50 :Colors.grey.shade900,
                          );
                        },
                        child: Container(
                          width: 30.0,
                          margin: EdgeInsetsDirectional.only(start: 5, end: 5),
                          padding: EdgeInsetsDirectional.all(6),
                          decoration: BoxDecoration(
                              color: Color(0xff00AD07),
                              borderRadius:
                              BorderRadius.all(Radius.circular(5))),
                          child: Icon(
                            Icons.copy,
                            color: Color(0xffFFFFFF),
                            size: 20,
                          ),
                        )),
                    InkWell(
                        onTap: () {
                          _isVisibleQRCodeDialog = true;
                          showQRCodeDialog(context, settingsStore,createdTransactionDetails.payinAddress, onDismiss: (buildContext){
                            _isVisibleQRCodeDialog = false;
                            Navigator.of(buildContext).pop(true);
                          });
                        },
                        child: Container(
                          width: 30.0,
                          padding: EdgeInsetsDirectional.all(6),
                          decoration: BoxDecoration(
                              color: settingsStore.isDarkTheme
                                  ? Color(0xff32324A)
                                  : Color(0xffFFFFFF),
                              borderRadius:
                              BorderRadius.all(Radius.circular(5))),
                          child: SvgPicture.asset(
                            'assets/images/swap/scan_qr.svg',
                            colorFilter: ColorFilter.mode(settingsStore.isDarkTheme
                                ? Color(0xffFFFFFF)
                                : Color(0xff222222), BlendMode.srcIn),
                            width: 20,
                            height: 20,
                          ),
                        ))
                  ],
                )
              ],
            ),
            SizedBox(
              height: 5,
            ),
            createdTransactionDetails.networkTo != null
                ? networkTextWidget(context,
                networkWithUppercase(createdTransactionDetails.networkTo))
                : networkTextWidget(context, "..."),
          ],
        ),
        //Time Remaining Details
        Container(
          width: MediaQuery.sizeOf(context).width,
          margin: EdgeInsetsDirectional.only(top: 20, bottom: 20),
          padding: EdgeInsetsDirectional.all(10),
          decoration: BoxDecoration(
              color: Color(0xff00AD07).withAlpha(25),
              borderRadius: BorderRadius.all(Radius.circular(8))),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width:MediaQuery.sizeOf(context).width,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 15,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffAFAFBE)
                          : Color(0xff737373),
                    ),
                    SizedBox(
                      width: 5,
                    ),
                    Flexible(
                      child: ValueListenableBuilder<String>(
                        valueListenable: pendingTransactionTimeRemaining,
                        builder: (context, value, child) => Text(
                            tr(context).swap_time_remaining(value),
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: settingsStore.isDarkTheme
                                    ? Color(0xffFFFFFF)
                                    : Color(0xff222222))),
                      ),
                    )
                  ],
                ),
              ),
              SizedBox(
                height: 10,
              ),
              Text(
                  tr(context).swap_send_funds_notice,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: settingsStore.isDarkTheme
                          ? Color(0xffFFFFFF)
                          : Color(0xff222222)))
            ],
          ),
        ),
        //Transaction Preview
        Container(
          margin: EdgeInsetsDirectional.only(start: 10.0, bottom: 10.0),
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
        Consumer<GetTransactionsProvider>(
            builder: (context, getTransactionsProvider, child) {
              this.getTransactionsProvider = getTransactionsProvider;
              _isInitialized = true;
              if(getTransactionsProvider.error != null && !_errorShown) {
                _errorShown = true;
                Fluttertoast.showToast(
                  msg: tr(context).networkErrorCheckConnection,
                  toastLength: Toast.LENGTH_SHORT,
                  gravity: ToastGravity.BOTTOM,
                  textColor: Colors.white,
                  backgroundColor: Color(0xff8B1C1C),
                );
              }
              if (getTransactionsProvider.loading) {
                return Center(child: circularProgressBar(Color(0xff0BA70F), 4.0));
              } else {
                if (getTransactionsProvider.loading == false &&
                    getTransactionsProvider.data!.result!.isNotEmpty) {
                  final transactionDetails = getTransactionsProvider.data?.result![0];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                                '${toStringAsFixed(transactionDetails?.amountExpectedFrom)} ${transactionDetails?.currencyFrom?.toUpperCase()}',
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
                                '1 ${transactionDetails!.currencyFrom?.toUpperCase()} ~ ${toStringAsFixed(transactionDetails.rate)} ${transactionDetails.currencyTo?.toUpperCase()}',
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
                                '${toStringAsFixed(transactionDetails.changellyFee)} ${transactionDetails.currencyTo?.toUpperCase()}',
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
                                '${toStringAsFixed(transactionDetails.networkFee)} ${transactionDetails.currencyTo?.toUpperCase()}',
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
                                tr(context).swap_confirmations,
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
                                formatBlockConfirmations(tr(context), transactionDetails.payinConfirmations),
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
                                '~ ${toStringAsFixed(transactionDetails.amountExpectedTo)} ${transactionDetails.currencyTo?.toUpperCase()}',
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
                    ],
                  );
                } else {
                  return Container();
                }
              }
            }),
        SizedBox(
          height: 20,
        )
      ],
    );
  }

  @override
  void dispose() {
    timer.cancel();
    clearIntervals();
    _getStatusStreamController.close();
    if(_isInitialized) {
      getTransactionsProvider.removeListener(_onStatusUpdate);
    }
    super.dispose();
  }
}
